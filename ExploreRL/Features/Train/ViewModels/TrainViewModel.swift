//
//  TrainViewModel.swift
//  ExploreRL
//

import Foundation
import Gymnazo
import MLX

@Observable
final class TrainViewModel {

    var envStates: [String: EnvLoadState] = [:]
    var envValueContracts: [String: EnvValueContract] = [:]
    var envSettings: [String: [String: SettingValue]] = [:]
    var trainingConfigs: [String: TrainingConfig] = [:]
    var trainingStates: [String: TrainingState] = [:]
    var renderSnapshots: [String: any Sendable] = [:]
    var reloadingEnvs: Set<String> = []
    var resettingEnvs: Set<String> = []
    var trainingTasks: [String: Task<Void, Never>] = [:] {
        didSet { TrainingActivity.shared.isTraining = !trainingTasks.isEmpty }
    }
    var trainingSegments: [String: Task<Void, any Error>] = [:]
    var trainingDevice = TrainingDevice.gpu
    var isTrainingActive = true
    var currentRunID: String?
    var savedBestRewards: [String: Double] = [:]
    var solvedAgents: [String: SavedSession] = [:]
    @ObservationIgnored var backgroundTaskStorage: AnyObject?
    var invalidSettingsEnvs: Set<String> = []
    var unappliedSettingsEnvs: Set<String> = []
    var flushTasks: [String: Task<Void, Never>] = [:]
    var accumulators: [String: TrainingAccumulator] = [:]
    var trainingTimings: [String: TrainingTiming] = [:]
    @ObservationIgnored var liveViews: [String: LiveViewState] = [:]
    var trainingPhases: [String: TrainingPhase] = [:]
    var snapshottingEnvs: Set<String> = []
    var openingSessions: [String: SavedSession] = [:]
    var parentSessionIDs: [String: UUID] = [:]
    var parentRevisions: [String: String] = [:]
    var recentRuns: [String: RecentRun] = [:]
    @ObservationIgnored var learningVersions: [String: LearningVersions] = [:]
    @ObservationIgnored var checkpointStores: [String: RunCheckpoints] = [:]
    var runCheckpoints: [String: [RunCheckpoint]] = [:]
    var checkpointNotices: [String: String] = [:]
    @ObservationIgnored var earlyStopMonitors: [String: EarlyStopMonitor] = [:]
    var refills: [String: ReplayRefill] = [:]
    var autoSaveNotices: [String: String] = [:]
    var savedRunCount = 0
    @ObservationIgnored var checkpointWrites: [String: Task<URL, any Error>] = [:]
    @ObservationIgnored var pendingSaves: Set<UUID> = []
    @ObservationIgnored var runSaves: [String: Task<Void, Never>] = [:]
    @ObservationIgnored var backgroundSaveTime: AnyObject?
    let storage: SessionStorage
    let autoSaveTiming: AutoSaveTiming?
    var sessionErrors: [String: String] = [:]
    var tabularAgents: [String: TabularAgent] = [:]
    var dqnAlgorithms: [String: DQN] = [:]
    var ppoAlgorithms: [String: PPO] = [:]
    var sacAlgorithms: [String: SAC] = [:]
    var td3Algorithms: [String: TD3] = [:]

    /// Runs are saved automatically only when `autoSaveTiming` is set.
    init(storage: SessionStorage = .shared, autoSaveTiming: AutoSaveTiming? = nil) {
        self.storage = storage
        self.autoSaveTiming = autoSaveTiming
    }

    func state(for id: String) -> EnvLoadState {
        envStates[id] ?? .idle
    }

    func env(for id: String) -> (any Env)? {
        if case .loaded(let env) = envStates[id] {
            return env
        }
        return nil
    }

    func isReloading(id: String) -> Bool {
        reloadingEnvs.contains(id)
    }

    func isResetting(id: String) -> Bool {
        resettingEnvs.contains(id)
    }

    func settings(for id: String) -> [String: SettingValue] {
        var defaults: [String: SettingValue] = [:]
        for setting in EnvSettingsConfig.settings(for: id) {
            defaults[setting.id] = setting.defaultValue
        }
        if let existing = envSettings[id] {
            for (key, value) in existing {
                defaults[key] = value
            }
        }
        return defaults
    }

    func updateSetting(for id: String, key: String, value: SettingValue) {
        if envSettings[id] == nil {
            envSettings[id] = settings(for: id)
        }
        envSettings[id]?[key] = value
    }

    func trainingConfig(for id: String) -> TrainingConfig {
        var config = trainingConfigs[id] ?? EnvironmentDefaults.config(for: id)

        if let env = env(for: id) {
            let available = availableAlgorithms(for: id, env: env)
            if !available.contains(config.algorithm), let first = available.first {
                config.algorithm = first
                config.totalTimesteps = EnvironmentDefaults.totalTimestepsDefault(
                    for: id,
                    algorithm: first
                )
                trainingConfigs[id] = config
            }
        }

        return config
    }

    func availableAlgorithms(for env: any Env) -> [AlgorithmType] {
        let hasDiscreteActions = env.actionSpace is Discrete
        let hasContinuousActions = env.actionSpace is Box
        let hasDiscreteObservations = env.observationSpace is Discrete
        let isTabularOnly: Bool = {
            if let tuple = env.observationSpace as? Tuple {
                return tuple.spaces.allSatisfy { $0 is Discrete }
            }
            return false
        }()

        return AlgorithmType.allCases.filter { algo in
            if algo.requiresDiscreteActions && !hasDiscreteActions {
                return false
            }
            if algo.requiresContinuousActions && !hasContinuousActions {
                return false
            }
            if algo.requiresDiscreteObservations && !hasDiscreteObservations && !isTabularOnly {
                return false
            }
            if isTabularOnly && !algo.isTabular {
                return false
            }
            return true
        }
    }

    func availableAlgorithms(for id: String, env: any Env) -> [AlgorithmType] {
        guard let contract = envValueContracts[id] else {
            return availableAlgorithms(for: env)
        }
        let hasDiscreteActions = contract.action.kind.isDiscrete
        let hasContinuousActions = contract.action.kind.isContinuous
        let hasDiscreteObservations = contract.observation.kind.isDiscrete
        let isTabularOnly: Bool = {
            if case .tuple = contract.observation.kind {
                return contract.observation.kind.isTabular
            }
            return false
        }()

        return AlgorithmType.allCases.filter { algorithm in
            if algorithm.requiresDiscreteActions && !hasDiscreteActions {
                return false
            }
            if algorithm.requiresContinuousActions && !hasContinuousActions {
                return false
            }
            if algorithm.requiresDiscreteObservations
                && !hasDiscreteObservations
                && !isTabularOnly
            {
                return false
            }
            if isTabularOnly && !algorithm.isTabular {
                return false
            }
            return true
        }
    }

    func updateTrainingConfig(for id: String, update: (inout TrainingConfig) -> Void) {
        guard trainingTasks[id] == nil, !snapshottingEnvs.contains(id) else { return }
        let oldConfig = trainingConfigs[id] ?? EnvironmentDefaults.config(for: id)
        var config = oldConfig
        update(&config)
        trainingConfigs[id] = config

        let algorithmChanged = config.algorithm != oldConfig.algorithm
        let tabularChanged = config.tabular != oldConfig.tabular
        let dqnChanged = config.dqn != oldConfig.dqn
        let ppoChanged = config.ppo != oldConfig.ppo
        let sacChanged = config.sac != oldConfig.sac

        if algorithmChanged {
            tabularAgents[id] = nil
            dqnAlgorithms[id] = nil
            ppoAlgorithms[id] = nil
            sacAlgorithms[id] = nil
            td3Algorithms[id] = nil
        } else if tabularChanged {
            tabularAgents[id] = nil
        } else if dqnChanged {
            dqnAlgorithms[id] = nil
        } else if ppoChanged {
            ppoAlgorithms[id] = nil
        } else if sacChanged {
            sacAlgorithms[id] = nil
        } else if config.td3 != oldConfig.td3 {
            td3Algorithms[id] = nil
        }
        if !hasAlgorithm(for: id) {
            parentSessionIDs[id] = nil
            recentRuns[id] = nil
            learningVersions[id] = nil
            setCheckpoints(nil, for: id)
            refills[id] = nil
        }
    }

    func trainingState(for id: String) -> TrainingState {
        trainingStates[id] ?? TrainingState()
    }

    func updateTrainingState(for id: String, update: (inout TrainingState) -> Void) {
        var state = trainingStates[id] ?? TrainingState()
        update(&state)
        trainingStates[id] = state
    }

    func flushAccumulator(for id: String) {
        guard let accumulator = accumulators[id] else { return }
        let pending = accumulator.drain()

        let currentTimestep = trainingState(for: id).currentTimestep
        guard
            pending.timestep != currentTimestep
                || !pending.episodes.isEmpty
                || !pending.metrics.isEmpty
                || pending.renderSnapshot != nil
                || pending.phase != nil
        else { return }

        if let phase = pending.phase { trainingPhases[id] = phase }
        if trainingTimings[id]?.isWaitingForStep == true {
            trainingTimings[id]?.noteStep(pending.timestep, now: .now)
        }

        updateTrainingState(for: id) { state in
            state.currentTimestep = pending.timestep
            state.explorationRate = pending.explorationRate

            for episode in pending.episodes {
                state.recordEpisode(
                    reward: episode.reward,
                    length: episode.length,
                    timestep: episode.timestep
                )
            }

            for metric in pending.metrics {
                state.recordTrainMetrics(metric.values, timestep: metric.timestep)
            }

            if pending.renderSnapshot != nil {
                state.renderVersion += 1
            }
        }

        if let snapshot = pending.renderSnapshot {
            renderSnapshots[id] = snapshot
        }
    }

    func startFlushLoop(for id: String) {
        flushTasks[id]?.cancel()
        flushTasks[id] = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                self.flushAccumulator(for: id)
                self.updateBackgroundTask()
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
    }

    func stopFlushLoop(for id: String) {
        flushTasks[id]?.cancel()
        flushTasks[id] = nil
    }

    func clearAll() {
        for task in trainingTasks.values {
            task.cancel()
        }
        for task in flushTasks.values {
            task.cancel()
        }
        trainingTasks.removeAll()
        currentRunID = nil
        flushTasks.removeAll()
        accumulators.removeAll()
        trainingTimings.removeAll()
        liveViews.removeAll()
        trainingPhases.removeAll()
        recentRuns.removeAll()
        learningVersions.removeAll()
        checkpointStores.removeAll()
        runCheckpoints.removeAll()
        checkpointNotices.removeAll()
        earlyStopMonitors.removeAll()
        refills.removeAll()
        autoSaveNotices.removeAll()
        tabularAgents.removeAll()
        dqnAlgorithms.removeAll()
        ppoAlgorithms.removeAll()
        sacAlgorithms.removeAll()
        td3Algorithms.removeAll()
        trainingStates.removeAll()
        envStates.removeAll()
        resettingEnvs.removeAll()
        envSettings.removeAll()
        trainingConfigs.removeAll()
        invalidSettingsEnvs.removeAll()
        unappliedSettingsEnvs.removeAll()
        renderSnapshots.removeAll()
    }

    var openEnvIDs: [String] {
        envStates.compactMap { id, state in
            if case .loaded = state { return id }
            return nil
        }
    }

    var activeTrainingIDs: Set<String> {
        Set(
            trainingStates.compactMap { id, state in
                state.status == .training ? id : nil
            }
        )
    }

    private var allowMultiEnvTraining: Bool {
        UserDefaults.standard.bool(
            forKey: AppPreferenceKeys.allowMultiEnvTraining
        )
    }

    func trainingPolicy(for id: String) -> TrainingPolicy {
        guard isTrainingActive else {
            return .denied("Return to the app to resume training")
        }
        guard !invalidSettingsEnvs.contains(id) else {
            return .denied("Fix invalid settings before starting training")
        }
        guard !unappliedSettingsEnvs.contains(id) else {
            let message = trainingState(for: id).currentTimestep > 0
                ? "Apply or discard settings changes before continuing"
                : "Finish editing settings before starting training"
            return .denied(message)
        }
        guard !resettingEnvs.contains(id), !snapshottingEnvs.contains(id), trainingTasks[id] == nil else {
            return .denied("Waiting for training to stop")
        }
        let status = trainingState(for: id).status
        if status == .training {
            return .denied("Already training")
        }
        let activeIDs = activeTrainingIDs.union(trainingTasks.keys)
        if activeIDs.contains(id) {
            return .denied("Already training")
        }
        if !allowMultiEnvTraining, let active = activeIDs.first {
            return .denied("\(active) is currently training")
        }
        return .allowed
    }

    func clampReplayHyperparameters(
        for env: any Env,
        bufferSize: inout Int,
        batchSize: inout Int
    ) {
        if let cap = imageReplayBufferCap(for: env) {
            bufferSize = min(bufferSize, cap)
        }
        batchSize = min(batchSize, max(1, bufferSize))
    }

    func imageReplayBufferCap(for env: any Env) -> Int? {
        guard env.observationSpace.dtype == .uint8 else { return nil }
        let pixels = env.observationSpace.shape?.reduce(1, *) ?? 0
        guard pixels > 10_000 else { return nil }
        return 300_000
    }
}

enum TrainingPolicy: Equatable {
    case allowed
    case denied(String)

    var isAllowed: Bool {
        if case .allowed = self { return true }
        return false
    }

    var reason: String? {
        if case .denied(let reason) = self { return reason }
        return nil
    }
}
