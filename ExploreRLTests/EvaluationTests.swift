import Gymnazo
import MLX
import Testing

@testable import ExploreRL

@Suite(.serialized)
struct EvaluationTests {
    @Test @MainActor
    func singleEnvironmentActionsPreserveShapeAndBoundsValidation() async throws {
        for shape in [[1], [1, 1]] {
            var environment = ConfiguredEnv(
                base: try await Gymnazo.make("MountainCarContinuous"),
                resetSeed: 42,
                resetOptions: [:]
            )
            _ = try environment.reset(seed: nil, options: nil)
            let step = try environment.step(MLXArray([Float(0.5)], shape))
            #expect(abs(step.reward + 0.025) < 1e-6)
        }
        for (values, shape) in [([Float(0), 0], [2, 1]), ([Float(2)], [1, 1])] {
            var environment = ConfiguredEnv(
                base: try await Gymnazo.make("MountainCarContinuous"),
                resetSeed: 42,
                resetOptions: [:]
            )
            _ = try environment.reset(seed: nil, options: nil)
            #expect(throws: GymnazoError.self) {
                try environment.step(MLXArray(values, shape))
            }
        }
    }

    @Test(arguments: [AlgorithmType.sac, .ppo, .td3]) @MainActor
    func pausedHeadlessContinuousTrainingSupportsRenderedEvaluation(
        algorithm: AlgorithmType
    ) async throws {
        let id = "MountainCarContinuous"
        let training = TrainViewModel()
        training.updateTrainingConfig(for: id) {
            $0.algorithm = algorithm
            $0.totalTimesteps = 100_000
            $0.renderDuringTraining = false
            $0.ppo.nSteps = 8
            $0.ppo.batchSize = 4
            $0.ppo.nEpochs = 1
            $0.ppo.netArch = [8]
            $0.sac.bufferSize = 64
            $0.sac.batchSize = 4
            $0.sac.learningStarts = 0
            $0.sac.trainFrequency = 1
            $0.sac.gradientSteps = 1
            $0.sac.netArch = [8]
            $0.sac.criticNetArch = [8]
            $0.td3.bufferSize = 64
            $0.td3.batchSize = 4
            $0.td3.learningStarts = 0
            $0.td3.netArch = [8]
        }
        await training.loadEnv(id: id)
        training.startTraining(for: id)
        let trainingDeadline = ContinuousClock.now.advanced(by: .seconds(15))
        while training.trainingState(for: id).status == .training,
            training.trainingState(for: id).currentTimestep < 8,
            ContinuousClock.now < trainingDeadline
        {
            try await Task.sleep(for: .milliseconds(10))
        }
        await training.pauseTraining(for: id)
        #expect(training.trainingState(for: id).status == .paused)
        #expect(training.trainingState(for: id).currentTimestep >= 8)
        let pausedSteps = training.trainingState(for: id).currentTimestep
        let snapshot = try await training.makeSnapshot(for: id)
        defer { SessionStorage.shared.discard(snapshot) }

        for renderEnabled in [false, true] {
            let evaluation = EvaluateViewModel()
            await evaluation.loadSession(
                snapshot.session,
                checkpointDirectory: snapshot.checkpointDirectory
            )
            #expect(evaluation.state.status == .idle)
            evaluation.state.totalEpisodes = 1
            evaluation.state.renderFPS = 0
            evaluation.state.renderEnabled = renderEnabled
            evaluation.startEvaluation()
            let deadline = ContinuousClock.now.advanced(by: .seconds(15))
            while evaluation.state.status == .running, ContinuousClock.now < deadline {
                try await Task.sleep(for: .milliseconds(10))
            }
            #expect(evaluation.state.status == .completed)
            #expect(evaluation.state.episodeLengths.count == 1)
            if renderEnabled {
                #expect(evaluation.renderSnapshot is MountainCarSnapshot)
                #expect(evaluation.state.renderVersion > 0)
            }
            await evaluation.finishEvaluation()
        }
        #expect(training.trainingState(for: id).status == .paused)
        #expect(training.trainingState(for: id).currentTimestep == pausedSteps)
    }

    @Test @MainActor
    func carRacingEvaluationUsesTrainingObservationWrappers() async throws {
        let id = "CarRacingDiscrete"
        let snapshot = try await trainedSnapshot(id: id) { config in
            config.algorithm = .ppo
            config.ppo.nSteps = 4
            config.ppo.batchSize = 4
            config.ppo.nEpochs = 1
        }
        defer { SessionStorage.shared.discard(snapshot) }

        for renderEnabled in [false, true] {
            let evaluation = EvaluateViewModel()
            await evaluation.loadSession(
                snapshot.session,
                checkpointDirectory: snapshot.checkpointDirectory
            )
            #expect(evaluation.state.status == .idle)
            #expect(evaluation.env?.observationSpace.shape == [84, 84, 4])
            evaluation.state.totalEpisodes = 1
            evaluation.state.renderFPS = 0
            evaluation.state.renderEnabled = renderEnabled
            evaluation.startEvaluation()
            let deadline = ContinuousClock.now.advanced(by: .seconds(30))
            while evaluation.state.status == .running,
                evaluation.state.currentStep < 5,
                ContinuousClock.now < deadline
            {
                try await Task.sleep(for: .milliseconds(10))
            }
            #expect(evaluation.state.currentStep >= 5)
            #expect(evaluation.state.status == .running)
            await evaluation.finishEvaluation()
        }
    }

    @Test @MainActor
    func seededEvaluationSeedsOnlyTheFirstEpisode() async throws {
        let id = "FrozenLake"
        let snapshot = try await trainedSnapshot(
            id: id,
            settings: ["seed": .string("7")]
        ) { config in
            config.algorithm = .qLearning
        }
        defer { SessionStorage.shared.discard(snapshot) }

        let evaluation = EvaluateViewModel()
        await evaluation.loadSession(
            snapshot.session,
            checkpointDirectory: snapshot.checkpointDirectory
        )
        evaluation.state.totalEpisodes = 8
        evaluation.state.renderEnabled = false
        evaluation.startEvaluation()
        let deadline = ContinuousClock.now.advanced(by: .seconds(15))
        while evaluation.state.status == .running, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(evaluation.state.status == .completed)
        #expect(evaluation.state.episodeLengths.count == 8)
        #expect(Set(evaluation.state.episodeLengths).count > 1)
        await evaluation.finishEvaluation()
    }

    @MainActor
    private func trainedSnapshot(
        id: String,
        settings: [String: SettingValue] = [:],
        configure: (inout TrainingConfig) -> Void
    ) async throws -> TrainingSnapshot {
        let training = TrainViewModel()
        for (key, value) in settings {
            training.updateSetting(for: id, key: key, value: value)
        }
        training.updateTrainingConfig(for: id) {
            configure(&$0)
            $0.totalTimesteps = 100_000
            $0.renderDuringTraining = false
        }
        await training.loadEnv(id: id)
        training.startTraining(for: id)
        let deadline = ContinuousClock.now.advanced(by: .seconds(30))
        while training.trainingState(for: id).status == .training,
            training.trainingState(for: id).currentTimestep < 8,
            ContinuousClock.now < deadline
        {
            try await Task.sleep(for: .milliseconds(10))
        }
        await training.pauseTraining(for: id)
        #expect(training.trainingState(for: id).currentTimestep >= 8)
        return try await training.makeSnapshot(for: id)
    }
}
