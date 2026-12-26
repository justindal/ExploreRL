import Foundation
import Gymnazo

@Observable
final class EvaluateViewModel {

    var state = EvaluationState()
    var env: (any Env)?
    var renderSnapshot: (any Sendable)?
    var isEvaluationActive = true

    private var agent: SessionAgent?
    private var valueEnv: AnyValueEnvironment?
    private var loadedSession: SavedSession?
    private var evalTask: Task<Void, Never>?
    private var loadRequestID = UUID()

    private let storage = SessionStorage.shared

    @MainActor
    func loadSession(_ session: SavedSession, checkpointDirectory: URL? = nil) async {
        let requestID = UUID()
        loadRequestID = requestID
        state.reset()
        state.status = .loading
        env = nil
        renderSnapshot = nil
        await clearAlgorithm()
        guard loadRequestID == requestID else { return }

        do {
            try checkLoad(requestID)
            try SessionCompatibility.validate(session)
            var previewEnv = try await SessionEnvironment.make(for: session)
            try checkLoad(requestID)
            _ = try previewEnv.reset(
                seed: SessionEnvironment.resetSeed(settings: session.envSettings),
                options: nil
            )

            let checkpointDir = checkpointDirectory ?? storage.checkpointDirectory(for: session.id)
            if !ObservationWrappers.isActive(
                for: session.environmentID, values: session.envSettings)
            {
                let nextValueEnv = try await makeValueEnv(for: session)
                try checkLoad(requestID)
                valueEnv = nextValueEnv
            }

            env = previewEnv

            let nextAgent = try await SessionAgent.load(session, from: checkpointDir)
            try checkLoad(requestID)
            agent = nextAgent

            loadedSession = session
            state.status = .idle
        } catch is CancellationError {
            if loadRequestID == requestID {
                env = nil
                state.status = .idle
            }
        } catch {
            guard loadRequestID == requestID else { return }
            env = nil
            state.status = .failed(
                SessionCompatibility.explain(error, loading: session).localizedDescription)
        }
    }

    private func checkLoad(_ requestID: UUID) throws {
        try Task.checkCancellation()
        guard loadRequestID == requestID else { throw CancellationError() }
    }

    @MainActor
    func startEvaluation() {
        guard isEvaluationActive else { return }
        guard state.status != .running, state.status != .loading, evalTask == nil else { return }
        guard env != nil, loadedSession != nil else {
            state.status = .failed("No agent loaded")
            return
        }

        state.episodeRewards = []
        state.episodeLengths = []
        state.currentEpisode = 0
        state.status = .running

        evalTask = Task { [weak self] in
            await self?.runEvaluation()
        }
    }

    func stopEvaluation() {
        evalTask?.cancel()
        if state.status == .running {
            state.status = .idle
        }
    }

    func setEvaluationActive(_ active: Bool) {
        isEvaluationActive = active
        if !active { stopEvaluation() }
    }

    @MainActor
    private func runEvaluation() async {
        defer { evalTask = nil }
        guard let session = loadedSession else { return }

        let totalEpisodes = state.totalEpisodes
        let renderEnabled = state.renderEnabled
        let renderFPS = state.renderFPS

        var callbacks = EvaluateCallbacks(
            onStep: { @Sendable [weak self] in
                await MainActor.run { [weak self] in
                    self?.state.recordStep()
                }
                return !Task.isCancelled
            },
            onEpisodeEnd: { @Sendable [weak self] reward, length in
                await MainActor.run { [weak self] in
                    self?.state.recordEpisode(reward: reward, length: length)
                }
            }
        )

        if renderEnabled {
            callbacks.onSnapshot = { @Sendable [weak self] snapshot in
                await MainActor.run { [weak self] in
                    self?.renderSnapshot = snapshot
                    self?.state.renderVersion += 1
                }
                if renderFPS > 0 {
                    try? await Task.sleep(for: .seconds(1.0 / Double(renderFPS)))
                }
            }
        }

        do {
            if !renderEnabled, let valueEnv {
                try await runValueEvaluation(
                    session: session,
                    environment: valueEnv,
                    episodes: totalEpisodes
                )
            } else {
                try await agent?.evaluate(episodes: totalEpisodes, callbacks: callbacks)
            }

            if !Task.isCancelled {
                state.status = .completed
            }
        } catch {
            if !Task.isCancelled {
                state.status = .failed(error.localizedDescription)
            }
        }
    }

    private func runValueEvaluation(
        session: SavedSession,
        environment: AnyValueEnvironment,
        episodes: Int
    ) async throws {
        let resetSeed = SessionEnvironment.resetSeed(settings: session.envSettings)
        let resetOptions = valueResetOptions(
            for: session.environmentID,
            settings: session.envSettings
        )
        for episode in 0..<episodes {
            try Task.checkCancellation()
            let reset = try await environment.reset(
                seed: episode == 0 ? resetSeed : nil,
                options: resetOptions
            )
            var observation = reset.observation
            var actionMask = reset.actionMask
            var reward = 0.0
            var length = 0
            var finished = false
            while !finished {
                try Task.checkCancellation()
                let action = try await valueAction(
                    for: observation,
                    actionMask: actionMask
                )
                let step = try await environment.step(action)
                observation = step.observation
                actionMask = step.actionMask
                reward += step.reward
                length += 1
                state.recordStep()
                finished = step.terminated || step.truncated
            }
            state.recordEpisode(reward: reward, length: length)
        }
    }

    private func valueAction(
        for observation: SpaceValue,
        actionMask: [Bool]?
    ) async throws -> SpaceValue {
        switch agent {
        case .tabular(let agent):
            return try await agent.act(
                observation: observation,
                actionMask: actionMask
            ).spaceValue
        case .dqn(let agent):
            return try await agent.act(
                observation: tensorObservation(observation),
                actionMask: actionMask
            ).spaceValue
        case .ppo(let agent):
            return try await agent.act(
                observation: tensorObservation(observation).elements,
                actionMask: actionMask
            ).spaceValue
        case .sac(let agent):
            return try await agent.act(
                observation: tensorObservation(observation)
            ).spaceValue
        case .td3(let agent):
            return try await agent.act(
                observation: tensorObservation(observation)
            ).spaceValue
        case nil:
            throw TrainError.invalidConfiguration("No agent is loaded")
        }
    }

    private func tensorObservation(_ observation: SpaceValue) throws -> TensorValue<Float> {
        switch observation {
        case .floatTensor(let value):
            return value
        case .continuous(let values, let shape):
            return try TensorValue(values, shape: shape)
        case .dictionary(let values) where loadedSession?.environmentID == MetroRunnerSettings.id:
            return try MetroRunnerObservation.flatten(values)
        default:
            throw TrainError.invalidConfiguration(
                "The loaded neural policy requires a float tensor observation"
            )
        }
    }

    func finishEvaluation() async {
        stopEvaluation()
        await clearAlgorithm()
    }

    private func clearAlgorithm() async {
        let previousEnvironment = valueEnv
        let previousTask = evalTask
        previousTask?.cancel()
        await previousTask?.value
        evalTask = nil
        valueEnv = nil
        agent = nil
        loadedSession = nil
        renderSnapshot = nil
        await previousEnvironment?.close()
    }

    private func makeValueEnv(for session: SavedSession) async throws -> AnyValueEnvironment {
        let maxSteps = SessionEnvironment.frozenLakeMaxSteps(
            for: session.environmentID,
            settings: session.envSettings
        )
        return try await Gymnazo.makeValue(
            session.environmentID,
            maxEpisodeSteps: maxSteps,
            options: try SessionEnvironment.options(
                for: session.environmentID,
                settings: session.envSettings
            )
        )
    }

    private func valueResetOptions(
        for envID: String,
        settings: [String: SettingValue]
    ) -> ValueResetOptions? {
        let options = SessionEnvironment.resetOptions(for: envID, settings: settings)
        var values: ValueResetOptions = [:]
        for (key, value) in options.storage {
            switch value {
            case let value as Bool:
                values[key] = .bool(value)
            case let value as Float:
                values[key] = .double(Double(value))
            case let value as Double:
                values[key] = .double(value)
            case let value as Int:
                values[key] = .discrete(value)
            case let value as String:
                values[key] = .text(value)
            default:
                continue
            }
        }
        return values.isEmpty ? nil : values
    }
}
