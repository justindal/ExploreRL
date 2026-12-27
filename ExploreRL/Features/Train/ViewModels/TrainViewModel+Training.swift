//
//  TrainViewModel+Training.swift
//  ExploreRL
//

import Foundation
import Gymnazo
import MLX

extension TrainViewModel {

    func startTraining(for id: String) {
        guard trainingPolicy(for: id).isAllowed else { return }
        if trainingState(for: id).status == .paused || (hasAlgorithm(for: id) && trainingState(for: id).currentTimestep > 0) {
            resumeTraining(for: id)
            return
        }

        guard let env = env(for: id) else {
            updateTrainingState(for: id) {
                $0.status = .failed("Environment not loaded")
            }
            return
        }

        let config = trainingConfig(for: id)
        let available = availableAlgorithms(for: id, env: env)

        guard available.contains(config.algorithm) else {
            updateTrainingState(for: id) {
                $0.status = .failed(
                    "Algorithm not compatible with this environment"
                )
            }
            return
        }

        updateTrainingState(for: id) { state in
            state.status = .training
            if state.currentTimestep == 0 {
                state.reset()
                state.status = .training
            }
            state.statusMessage = nil
        }

        if trainingTimings[id] == nil
            || trainingState(for: id).currentTimestep == 0
        {
            trainingTimings[id] = TrainingTiming(startedAt: .now)
        }

        let accumulator = TrainingAccumulator()
        trainingPhases[id] = .preparing
        accumulators[id] = accumulator
        startFlushLoop(for: id)
        currentRunID = id
        beginLearningVersions(for: id)
        beginCheckpoints(for: id)
        beginEarlyStopping(for: id)
        beginRecentRun(for: id)
        beginBackgroundTask(for: id)

        trainingTasks[id] = Task { [weak self] in
            await self?.runTraining(
                for: id,
                config: config,
                accumulator: accumulator,
                isResuming: false
            )
        }
    }

    @MainActor
    func pauseTraining(for id: String) async {
        guard let task = trainingTasks[id] else { return }
        trainingTimings[id]?.pause(at: .now)
        updateTrainingState(for: id) { $0.status = .paused }
        task.cancel()
        await task.value
    }

    func resumeTraining(for id: String) {
        guard trainingState(for: id).status != .training else { return }
        guard trainingState(for: id).currentTimestep < trainingConfig(for: id).totalTimesteps else { return }
        guard trainingPolicy(for: id).isAllowed else { return }
        guard trainingTasks[id] == nil else { return }
        updateTrainingState(for: id) {
            $0.status = .training
            $0.statusMessage = nil
        }

        if trainingTimings[id] == nil {
            trainingTimings[id] = TrainingTiming(startedAt: .now, initialTimestep: trainingState(for: id).currentTimestep)
        } else {
            trainingTimings[id]?.resume(at: .now)
        }

        let accumulator = accumulators[id] ?? TrainingAccumulator(
            initialTimestep: trainingState(for: id).currentTimestep,
            episodes: EpisodeTally(trainingState(for: id)))
        trainingPhases[id] = .preparing
        accumulators[id] = accumulator
        startFlushLoop(for: id)
        currentRunID = id
        beginLearningVersions(for: id)
        beginCheckpoints(for: id)
        beginEarlyStopping(for: id)
        beginRecentRun(for: id)
        beginBackgroundTask(for: id)

        let config = trainingConfig(for: id)
        trainingTasks[id] = Task { [weak self] in
            await self?.runTraining(
                for: id,
                config: config,
                accumulator: accumulator,
                isResuming: true
            )
        }
    }

    @MainActor
    func resetTraining(for id: String) async {
        guard !resettingEnvs.contains(id), !snapshottingEnvs.contains(id) else { return }
        resettingEnvs.insert(id)
        defer { resettingEnvs.remove(id) }

        let trainingTask = trainingTasks[id]
        let tabularAgent = tabularAgents[id]
        let dqn = dqnAlgorithms[id]
        let ppo = ppoAlgorithms[id]
        let sac = sacAlgorithms[id]
        let td3 = td3Algorithms[id]

        trainingTask?.cancel()
        await tabularAgent?.stop()
        await dqn?.stop()
        await ppo?.stop()
        await sac?.stop()
        await td3?.stop()
        if let trainingTask {
            await trainingTask.value
        }

        trainingTasks[id] = nil
        stopFlushLoop(for: id)
        accumulators[id]?.reset()
        accumulators[id] = nil
        trainingTimings[id] = nil
        trainingPhases[id] = nil
        parentSessionIDs[id] = nil
        recentRuns[id] = nil
        learningVersions[id] = nil
        setCheckpoints(nil, for: id)
        checkpointNotices[id] = nil
        refills[id] = nil
        autoSaveNotices[id] = nil
        tabularAgents[id] = nil
        dqnAlgorithms[id] = nil
        ppoAlgorithms[id] = nil
        sacAlgorithms[id] = nil
        td3Algorithms[id] = nil
        renderSnapshots[id] = nil
        updateTrainingState(for: id) { $0.reset() }
        if currentRunID == id { currentRunID = nil }
        await reloadEnv(id: id)
    }

    func activeTrainingElapsed(for id: String) -> TimeInterval {
        trainingTimings[id]?.activeElapsed(now: .now) ?? 0
    }

    @MainActor
    func runTraining(
        for id: String,
        config: TrainingConfig,
        accumulator: TrainingAccumulator,
        isResuming: Bool = false
    ) async {
        guard env(for: id) != nil else {
            updateTrainingState(for: id) {
                $0.status = .failed("Environment not loaded")
            }
            return
        }

        defer {
            trainingTimings[id]?.pause(at: .now)
            flushAccumulator(for: id)
            stopFlushLoop(for: id)
            saveRun(for: id)
            trainingTasks[id] = nil
            trainingPhases[id] = nil
            updateBackgroundTask()
        }

        do {
            var resumes = isResuming
            _ = try? await checkpointWrites[id]?.value
            while true {
                try Task.checkCancellation()
                let device = trainingDevice
                let isFinished = try await runSegment(
                    for: id, config: config, accumulator: accumulator, isResuming: resumes, on: device
                )
                if isFinished { break }
                resumes = true
                if !isTrainingActive {
                    saveRun(for: id)
                    _ = try? await checkpointWrites[id]?.value
                }
            }
        } catch is CancellationError {
            updateTrainingState(for: id) { $0.status = .paused }
            return
        } catch {
            updateTrainingState(for: id) {
                $0.status = .failed(error.localizedDescription)
            }
            return
        }

        if trainingState(for: id).status == .training {
            completeRun(for: id)
        }
    }

    private func runSegment(
        for id: String,
        config: TrainingConfig,
        accumulator: TrainingAccumulator,
        isResuming: Bool,
        on device: TrainingDevice
    ) async throws -> Bool {
        syncLiveView(for: id)
        let liveView = device == .gpu ? liveView(for: id) : nil
        let segment = Task {
            try await device.run {
                try await self.runAlgorithm(
                    for: id, config: config, accumulator: accumulator, isResuming: isResuming,
                    liveView: liveView
                )
            }
        }
        trainingSegments[id] = segment
        defer { trainingSegments[id] = nil }
        let result = await withTaskCancellationHandler {
            await segment.result
        } onCancel: {
            segment.cancel()
        }

        try Task.checkCancellation()
        if segment.isCancelled {
            flushAccumulator(for: id)
            return trainingState(for: id).currentTimestep >= config.totalTimesteps
                || earlyStopMonitors[id]?.stop != nil
        }
        try result.get()
        return true
    }

    private func runAlgorithm(
        for id: String,
        config: TrainingConfig,
        accumulator: TrainingAccumulator,
        isResuming: Bool,
        liveView: LiveViewState?
    ) async throws {
        try Task.checkCancellation()
        try await TrainingDevice.prepare {
            try await self.prepareAlgorithm(for: id, config: config)
        }
        try await refillReplayData(for: id, config: config) {
            try await self.runLearning(
                for: id, config: config, accumulator: accumulator, isResuming: true,
                liveView: liveView)
        }
        try await runLearning(
            for: id, config: config, accumulator: accumulator, isResuming: isResuming,
            liveView: liveView)
    }

    private func runLearning(
        for id: String,
        config: TrainingConfig,
        accumulator: TrainingAccumulator,
        isResuming: Bool,
        liveView: LiveViewState?
    ) async throws {
        let totalTimesteps = config.totalTimesteps
        switch config.algorithm {
        case .qLearning, .sarsa:
            try await runTabularTraining(
                id: id,
                config: config,
                totalTimesteps: totalTimesteps,
                liveView: liveView,
                accumulator: accumulator
            )
        case .dqn:
            try await runDQNTraining(
                id: id,
                config: config,
                totalTimesteps: totalTimesteps,
                liveView: liveView,
                isResuming: isResuming,
                accumulator: accumulator
            )
        case .ppo:
            try await runPPOTraining(
                id: id,
                config: config,
                totalTimesteps: totalTimesteps,
                liveView: liveView,
                isResuming: isResuming,
                accumulator: accumulator
            )
        case .sac:
            try await runSACTraining(
                id: id,
                config: config,
                totalTimesteps: totalTimesteps,
                liveView: liveView,
                isResuming: isResuming,
                accumulator: accumulator
            )
        case .td3:
            try await runTD3Training(
                id: id,
                config: config,
                totalTimesteps: totalTimesteps,
                liveView: liveView,
                isResuming: isResuming,
                accumulator: accumulator
            )
        }
    }

    private func prepareAlgorithm(for id: String, config: TrainingConfig) async throws {
        guard let env = env(for: id) else { throw TrainError.environmentNotLoaded }
        switch config.algorithm {
        case .qLearning, .sarsa: break
        case .dqn: _ = try await dqnAlgorithm(for: id, env: env, config: config)
        case .ppo: _ = try await ppoAlgorithm(for: id, env: env, config: config)
        case .sac: _ = try await sacAlgorithm(for: id, env: env, config: config)
        case .td3: _ = try await td3Algorithm(for: id, env: env, config: config)
        }
    }

    func runTabularTraining(
        id: String,
        config: TrainingConfig,
        totalTimesteps: Int,
        liveView: LiveViewState?,
        accumulator: TrainingAccumulator
    ) async throws {
        guard env(for: id) != nil else {
            throw TrainError.environmentNotLoaded
        }

        let agent: TabularAgent
        if let existing = tabularAgents[id] {
            agent = existing
        } else {
            let tabularConfig = TabularConfig(
                learningRate: config.tabular.learningRate,
                gamma: config.tabular.gamma,
                epsilon: config.tabular.epsilon,
                epsilonDecay: config.tabular.epsilonDecay,
                minEpsilon: config.tabular.minEpsilon
            )
            let updateRule: TabularAgent.UpdateRule =
                config.algorithm == .sarsa ? .sarsa : .qLearning
            let algorithmEnv = try await makeAlgorithmEnv(for: id)
            agent = try TabularAgent(
                env: algorithmEnv,
                updateRule: updateRule,
                config: tabularConfig,
                seed: config.seedValue
            )
            tabularAgents[id] = agent
        }

        let callbacks = makeCallbacks(
            for: id,
            accumulator: accumulator,
            liveView: liveView,
            trackExplorationRate: true,
            onFlush: { [weak self] in self?.flushAccumulator(for: id) }
        )

        try Task.checkCancellation()
        try await agent.learn(
            totalTimesteps: totalTimesteps,
            callbacks: agentCallbacks(for: id),
            events: callbacks,
            resetProgress: false
        )

    }

    func runDQNTraining(
        id: String,
        config: TrainingConfig,
        totalTimesteps: Int,
        liveView: LiveViewState?,
        isResuming: Bool = false,
        accumulator: TrainingAccumulator
    ) async throws {
        guard let env = env(for: id) else {
            throw TrainError.environmentNotLoaded
        }

        let dqn = try await dqnAlgorithm(for: id, env: env, config: config)

        if !isResuming {
            let dqnSettings = sanitizedDQNHyperparameters(config.dqn, env: env)
            updateTrainingState(for: id) { s in
                s.currentTimestep = 0
                s.explorationRate = dqnSettings.explorationInitialEps
            }
            trainingTimings[id] = TrainingTiming(startedAt: .now)
        }

        let callbacks = makeCallbacks(
            for: id,
            accumulator: accumulator,
            liveView: liveView,
            trackExplorationRate: true,
            onFlush: { [weak self] in self?.flushAccumulator(for: id) },
            onBufferAllocated: { @Sendable @MainActor [weak self] info in
                self?.updateTrainingState(for: id) {
                    $0.statusMessage = bufferCapMessage(info)
                }
            }
        )

        try Task.checkCancellation()
        try await dqn.learn(
            totalTimesteps: totalTimesteps,
            callbacks: agentCallbacks(for: id),
            events: callbacks,
            resetProgress: !isResuming
        )

    }

    func dqnAlgorithm(for id: String, env: any Env, config: TrainingConfig, restoringFrom checkpoint: URL? = nil)
        async throws -> DQN
    {
        if checkpoint == nil, let existing = dqnAlgorithms[id] {
            return existing
        }

        guard env.actionSpace is Discrete else {
            throw TrainError.invalidConfiguration(
                "DQN requires a discrete action space"
            )
        }
        let dqnSettings = sanitizedDQNHyperparameters(config.dqn, env: env)

        let trainFrequency = TrainFrequency(
            frequency: max(1, dqnSettings.trainFrequency),
            unit: trainFrequencyUnit(from: dqnSettings.trainFrequencyUnit)
        )
        let gradientSteps = gradientSteps(
            mode: dqnSettings.gradientStepsMode,
            count: dqnSettings.gradientSteps
        )
        let maxGradNorm =
            dqnSettings.maxGradNorm > 0 ? dqnSettings.maxGradNorm : nil

        let dqnConfig = DQNConfig(
            bufferSize: dqnSettings.bufferSize,
            learningStarts: dqnSettings.learningStarts,
            batchSize: dqnSettings.batchSize,
            tau: dqnSettings.tau,
            gamma: dqnSettings.gamma,
            trainFrequency: trainFrequency,
            gradientSteps: gradientSteps,
            targetUpdateInterval: dqnSettings.targetUpdateInterval,
            explorationFraction: dqnSettings.explorationFraction,
            explorationInitialEps: dqnSettings.explorationInitialEps,
            explorationFinalEps: dqnSettings.explorationFinalEps,
            maxGradNorm: maxGradNorm,
            optimizeMemoryUsage: dqnSettings.optimizeMemoryUsage,
            handleTimeoutTermination: dqnSettings.handleTimeoutTermination,
            replayFrameStack: replayFrameStackConfig(for: id),
            doubleQ: dqnSettings.doubleQ,
            nSteps: dqnSettings.targetSteps,
            prioritizedReplay: dqnSettings.prioritizedReplay ? PrioritizedReplay() : nil
        )

        let policyConfig = DQNPolicyConfig(
            netArch: dqnSettings.netArch,
            featuresExtractor: .auto,
            activation: activationConfig(from: dqnSettings.activation),
            normalizeImages: dqnSettings.normalizeImages,
            dueling: dqnSettings.dueling
        )

        let optimizerConfig = DQNOptimizerConfig(
            optimizer: .adam(
                beta1: dqnSettings.optimizerBeta1,
                beta2: dqnSettings.optimizerBeta2,
                eps: dqnSettings.optimizerEps
            )
        )

        let learningRate = learningRateSchedule(
            schedule: dqnSettings.learningRateSchedule,
            initial: Double(dqnSettings.learningRate),
            final: Double(dqnSettings.learningRateFinal),
            decayRate: Double(dqnSettings.learningRateDecayRate),
            minValue: Double(dqnSettings.learningRateMinValue),
            milestones: parseMilestones(dqnSettings.learningRateMilestones),
            gamma: Double(dqnSettings.learningRateGamma),
            warmupEnabled: dqnSettings.warmupEnabled,
            warmupFraction: dqnSettings.warmupFraction,
            warmupInitial: Double(dqnSettings.warmupInitialValue)
        )

        let algorithmEnv = try await makeAlgorithmEnv(for: id)
        let dqn: DQN
        if let checkpoint {
            dqn = try await DQN.load(
                from: checkpoint, env: algorithmEnv, config: dqnConfig, learningRate: learningRate
            )
        } else {
            dqn = try DQN(
                env: algorithmEnv,
                learningRate: learningRate,
                policyConfig: policyConfig,
                config: dqnConfig,
                optimizerConfig: optimizerConfig,
                seed: config.seedValue
            )
        }

        dqnAlgorithms[id] = dqn
        return dqn
    }

    func runSACTraining(
        id: String,
        config: TrainingConfig,
        totalTimesteps: Int,
        liveView: LiveViewState?,
        isResuming: Bool = false,
        accumulator: TrainingAccumulator
    ) async throws {
        guard let env = env(for: id) else {
            throw TrainError.environmentNotLoaded
        }

        let sac = try await sacAlgorithm(for: id, env: env, config: config)

        if !isResuming {
            updateTrainingState(for: id) { s in
                s.currentTimestep = 0
            }
        }

        let callbacks = makeCallbacks(
            for: id,
            accumulator: accumulator,
            liveView: liveView,
            trackExplorationRate: false,
            onFlush: { [weak self] in self?.flushAccumulator(for: id) },
            onBufferAllocated: { @Sendable @MainActor [weak self] info in
                self?.updateTrainingState(for: id) {
                    $0.statusMessage = bufferCapMessage(info)
                }
            }
        )

        try Task.checkCancellation()
        try await sac.learn(
            totalTimesteps: totalTimesteps,
            callbacks: agentCallbacks(for: id),
            events: callbacks,
            resetProgress: !isResuming
        )

    }

    func sacAlgorithm(for id: String, env: any Env, config: TrainingConfig, restoringFrom checkpoint: URL? = nil)
        async throws -> SAC
    {
        if checkpoint == nil, let existing = sacAlgorithms[id] {
            return existing
        }
        let sacSettings = sanitizedSACHyperparameters(config.sac, env: env)

        let trainFrequency = TrainFrequency(
            frequency: max(1, sacSettings.trainFrequency),
            unit: trainFrequencyUnit(from: sacSettings.trainFrequencyUnit)
        )
        let gradientSteps = gradientSteps(
            mode: sacSettings.gradientStepsMode,
            count: sacSettings.gradientSteps
        )

        let offPolicyConfig = OffPolicyConfig(
            bufferSize: sacSettings.bufferSize,
            learningStarts: sacSettings.learningStarts,
            batchSize: sacSettings.batchSize,
            tau: sacSettings.tau,
            gamma: sacSettings.gamma,
            trainFrequency: trainFrequency,
            gradientSteps: gradientSteps,
            targetUpdateInterval: sacSettings.targetUpdateInterval,
            optimizeMemoryUsage: sacSettings.optimizeMemoryUsage,
            handleTimeoutTermination: sacSettings.handleTimeoutTermination,
            replayFrameStack: replayFrameStackConfig(for: id),
            useSDEAtWarmup: sacSettings.useSDEAtWarmup,
            sdeSampleFreq: sacSettings.sdeSampleFreq,
            sdeSupported: true
        )

        let netArch: NetArch =
            sacSettings.useSeparateNetworks
            ? .separate(
                actor: sacSettings.netArch,
                critic: sacSettings.criticNetArch
            )
            : .shared(sacSettings.netArch)

        let actorFeaturesExtractor: FeaturesExtractorConfig = .auto
        let criticFeaturesExtractor: FeaturesExtractorConfig? =
            sacSettings.shareFeaturesExtractor ? nil : .auto
        let actorActivation = activationConfig(from: sacSettings.activation)
        let criticActivation = activationConfig(
            from: sacSettings.shareFeaturesExtractor
                ? sacSettings.activation : sacSettings.criticActivation
        )
        let criticNormalizeImages =
            sacSettings.shareFeaturesExtractor
            ? sacSettings.normalizeImages
            : sacSettings.criticNormalizeImages
        let criticNetArch =
            sacSettings.useSeparateNetworks ? sacSettings.criticNetArch : nil

        let networksConfig = SACNetworksConfig(
            actor: SACActorConfig(
                netArch: netArch,
                featuresExtractor: actorFeaturesExtractor,
                activation: actorActivation,
                useSDE: sacSettings.useSDE,
                logStdInit: sacSettings.logStdInit,
                fullStd: sacSettings.fullStd,
                clipMean: sacSettings.clipMean,
                normalizeImages: sacSettings.normalizeImages
            ),
            critic: SACCriticConfig(
                netArch: criticNetArch,
                nCritics: sacSettings.nCritics,
                shareFeaturesExtractor: sacSettings.shareFeaturesExtractor,
                featuresExtractor: criticFeaturesExtractor,
                normalizeImages: criticNormalizeImages,
                activation: criticActivation
            )
        )

        let entCoef: EntropyCoef =
            sacSettings.autoEntropyTuning
            ? .auto(init: sacSettings.autoEntropyInit)
            : .fixed(sacSettings.fixedEntCoef)
        let targetEntropy =
            sacSettings.useTargetEntropy ? sacSettings.targetEntropy : nil
        let entropyOptimizer: OptimizerConfig? =
            sacSettings.autoEntropyTuning
            ? .adam(
                beta1: sacSettings.optimizerEntropyBeta1,
                beta2: sacSettings.optimizerEntropyBeta2,
                eps: sacSettings.optimizerEntropyEps
            )
            : nil
        let optimizerConfig = SACOptimizerConfig(
            actor: .adam(
                beta1: sacSettings.optimizerActorBeta1,
                beta2: sacSettings.optimizerActorBeta2,
                eps: sacSettings.optimizerActorEps
            ),
            critic: .adam(
                beta1: sacSettings.optimizerCriticBeta1,
                beta2: sacSettings.optimizerCriticBeta2,
                eps: sacSettings.optimizerCriticEps
            ),
            entropy: entropyOptimizer
        )

        let learningRate = learningRateSchedule(
            schedule: sacSettings.learningRateSchedule,
            initial: Double(sacSettings.learningRate),
            final: Double(sacSettings.learningRateFinal),
            decayRate: Double(sacSettings.learningRateDecayRate),
            minValue: Double(sacSettings.learningRateMinValue),
            milestones: parseMilestones(sacSettings.learningRateMilestones),
            gamma: Double(sacSettings.learningRateGamma),
            warmupEnabled: sacSettings.warmupEnabled,
            warmupFraction: sacSettings.warmupFraction,
            warmupInitial: Double(sacSettings.warmupInitialValue)
        )

        let algorithmEnv = try await makeAlgorithmEnv(for: id)
        let sac: SAC
        if let checkpoint {
            sac = try await SAC.load(
                from: checkpoint, env: algorithmEnv, config: offPolicyConfig, learningRate: learningRate
            )
        } else {
            sac = try SAC(
                env: algorithmEnv,
                learningRate: learningRate,
                networksConfig: networksConfig,
                config: offPolicyConfig,
                optimizerConfig: optimizerConfig,
                entCoef: entCoef,
                targetEntropy: targetEntropy,
                seed: config.seedValue
            )
        }

        sacAlgorithms[id] = sac
        return sac
    }

    private func sanitizedDQNHyperparameters(
        _ values: DQNHyperparameters,
        env: any Env
    ) -> DQNHyperparameters {
        var output = sanitizedDQNHyperparameters(values)
        clampReplayHyperparameters(
            for: env, bufferSize: &output.bufferSize, batchSize: &output.batchSize)
        return output
    }

    private func sanitizedDQNHyperparameters(_ values: DQNHyperparameters) -> DQNHyperparameters {
        var output = values
        output.learningRate = max(output.learningRate, 1e-12)
        output.learningRateFinal = max(output.learningRateFinal, 0.0)
        output.learningRateDecayRate = max(output.learningRateDecayRate, 1e-6)
        output.learningRateMinValue = max(output.learningRateMinValue, 0.0)
        output.learningRateGamma = max(output.learningRateGamma, 1e-6)
        output.warmupFraction = clamp(output.warmupFraction, min: 0.0, max: 1.0)
        output.warmupInitialValue = max(output.warmupInitialValue, 0.0)
        output.bufferSize = max(1, output.bufferSize)
        output.batchSize = max(1, output.batchSize)
        output.learningStarts = max(0, output.learningStarts)
        output.gamma = clamp(output.gamma, min: 0.0, max: 1.0)
        output.tau = clamp(output.tau, min: 0.0, max: 1.0)
        output.explorationFraction = clamp(output.explorationFraction, min: 1e-9, max: 1.0)
        output.explorationInitialEps = clamp(output.explorationInitialEps, min: 0.0, max: 1.0)
        output.explorationFinalEps = clamp(
            output.explorationFinalEps,
            min: 0.0,
            max: output.explorationInitialEps
        )
        output.targetUpdateInterval = max(1, output.targetUpdateInterval)
        output.trainFrequency = max(1, output.trainFrequency)
        output.gradientSteps = output.gradientSteps == -1 ? -1 : max(1, output.gradientSteps)
        output.targetSteps = max(1, output.targetSteps)
        output.maxGradNorm = max(0.0, output.maxGradNorm)
        output.netArch = output.netArch.filter { $0 > 0 }
        if output.netArch.isEmpty {
            output.netArch = [64, 64]
        }
        output.optimizerBeta1 = clamp(output.optimizerBeta1, min: 0.0, max: 0.999_999)
        output.optimizerBeta2 = clamp(output.optimizerBeta2, min: 0.0, max: 0.999_999)
        output.optimizerEps = max(output.optimizerEps, 1e-12)
        if output.optimizeMemoryUsage && output.handleTimeoutTermination {
            output.optimizeMemoryUsage = false
        }
        return output
    }

    private func sanitizedSACHyperparameters(
        _ values: SACHyperparameters,
        env: any Env
    ) -> SACHyperparameters {
        var output = sanitizedSACHyperparameters(values)
        clampReplayHyperparameters(
            for: env, bufferSize: &output.bufferSize, batchSize: &output.batchSize)
        return output
    }

    private func sanitizedSACHyperparameters(_ values: SACHyperparameters) -> SACHyperparameters {
        var output = values
        output.learningRate = max(output.learningRate, 1e-12)
        output.learningRateFinal = max(output.learningRateFinal, 0.0)
        output.learningRateDecayRate = max(output.learningRateDecayRate, 1e-6)
        output.learningRateMinValue = max(output.learningRateMinValue, 0.0)
        output.learningRateGamma = max(output.learningRateGamma, 1e-6)
        output.warmupFraction = clamp(output.warmupFraction, min: 0.0, max: 1.0)
        output.warmupInitialValue = max(output.warmupInitialValue, 0.0)
        output.bufferSize = max(1, output.bufferSize)
        output.batchSize = max(1, output.batchSize)
        output.learningStarts = max(0, output.learningStarts)
        output.gamma = clamp(output.gamma, min: 0.0, max: 1.0)
        output.tau = clamp(output.tau, min: 0.0, max: 1.0)
        output.targetUpdateInterval = max(1, output.targetUpdateInterval)
        output.trainFrequency = max(1, output.trainFrequency)
        output.gradientSteps = output.gradientSteps == -1 ? -1 : max(1, output.gradientSteps)
        output.autoEntropyInit = max(output.autoEntropyInit, 1e-6)
        output.fixedEntCoef = max(output.fixedEntCoef, 0.0)
        output.netArch = output.netArch.filter { $0 > 0 }
        if output.netArch.isEmpty {
            output.netArch = [256, 256]
        }
        output.criticNetArch = output.criticNetArch.filter { $0 > 0 }
        if output.criticNetArch.isEmpty {
            output.criticNetArch = output.netArch
        }
        output.sdeSampleFreq =
            output.sdeSampleFreq < 0 ? -1 : output.sdeSampleFreq
        output.clipMean = max(output.clipMean, 0.0)
        output.nCritics = max(1, output.nCritics)
        output.optimizerActorBeta1 = clamp(
            output.optimizerActorBeta1,
            min: 0.0,
            max: 0.999_999
        )
        output.optimizerActorBeta2 = clamp(
            output.optimizerActorBeta2,
            min: 0.0,
            max: 0.999_999
        )
        output.optimizerActorEps = max(output.optimizerActorEps, 1e-12)
        output.optimizerCriticBeta1 = clamp(
            output.optimizerCriticBeta1,
            min: 0.0,
            max: 0.999_999
        )
        output.optimizerCriticBeta2 = clamp(
            output.optimizerCriticBeta2,
            min: 0.0,
            max: 0.999_999
        )
        output.optimizerCriticEps = max(output.optimizerCriticEps, 1e-12)
        output.optimizerEntropyBeta1 = clamp(
            output.optimizerEntropyBeta1,
            min: 0.0,
            max: 0.999_999
        )
        output.optimizerEntropyBeta2 = clamp(
            output.optimizerEntropyBeta2,
            min: 0.0,
            max: 0.999_999
        )
        output.optimizerEntropyEps = max(output.optimizerEntropyEps, 1e-12)
        if output.optimizeMemoryUsage && output.handleTimeoutTermination {
            output.optimizeMemoryUsage = false
        }
        return output
    }

    func clamp<T: Comparable>(_ value: T, min minValue: T, max maxValue: T) -> T {
        min(max(value, minValue), maxValue)
    }

    func trainFrequencyUnit(from raw: String) -> TrainFrequencyUnit {
        switch raw.lowercased() {
        case "episode":
            return .episode
        default:
            return .step
        }
    }

    func gradientSteps(mode: GradientStepsMode, count: Int) -> GradientSteps {
        if count < 0 {
            return .asCollectedSteps
        }
        if mode == .asCollectedSteps {
            return .asCollectedSteps
        }
        return .fixed(max(1, count))
    }

    func activationConfig(from raw: String) -> ActivationConfig {
        switch raw.lowercased() {
        case "relu":
            return .relu
        case "tanh":
            return .tanh
        default:
            return .relu
        }
    }

    func learningRateSchedule(
        schedule: String,
        initial: Double,
        final: Double,
        decayRate: Double,
        minValue: Double,
        milestones: [Double],
        gamma: Double,
        warmupEnabled: Bool,
        warmupFraction: Double,
        warmupInitial: Double
    ) -> any LearningRateSchedule {
        let base: any LearningRateSchedule
        switch schedule.lowercased() {
        case "linear":
            base = LinearSchedule(initialValue: initial, finalValue: final)
        case "exponential":
            base = ExponentialSchedule(
                initialValue: initial,
                decayRate: decayRate
            )
        case "step":
            base = StepSchedule(
                initialValue: initial,
                milestones: milestones,
                gamma: gamma
            )
        case "cosine":
            base = CosineAnnealingSchedule(
                initialValue: initial,
                minValue: minValue
            )
        default:
            base = ConstantLearningRate(initial)
        }

        if warmupEnabled, warmupFraction > 0 {
            return WarmupSchedule(
                baseSchedule: base,
                warmupFraction: warmupFraction,
                warmupInitialValue: warmupInitial
            )
        }
        return base
    }

    func parseMilestones(_ raw: String) -> [Double] { LearningRateMilestones.parse(raw) }
}

func makeCallbacks(
    for id: String,
    accumulator: TrainingAccumulator,
    liveView: LiveViewState?,
    trackExplorationRate: Bool = true,
    onFlush: @Sendable @MainActor @escaping () -> Void,
    onBufferAllocated: LearnCallbacks.OnBufferAllocatedCallback? = nil
) -> LearnCallbacks {
    let snapshotHandler: LearnCallbacks.OnSnapshotCallback? =
        liveView.map { liveView in
            { @Sendable (snapshot: any Sendable) in
                let speed = liveView.speed
                accumulator.recordSnapshot(snapshot)
                if accumulator.shouldDisplaySnapshot(renderFPS: speed) {
                    Task { @MainActor in onFlush() }
                }
                if speed > 0 {
                    try? await Task.sleep(for: .seconds(1.0 / Double(speed)))
                }
            }
        }

    return LearnCallbacks(
        onStep: { @Sendable currentStep, _, explorationRate in
            let rateToRecord: Double? =
                trackExplorationRate ? explorationRate : nil
            accumulator.recordStep(
                timestep: currentStep,
                explorationRate: rateToRecord
            )
            return !Task.isCancelled
        },
        onEpisodeEnd: { @Sendable reward, length in
            accumulator.recordEpisode(reward: reward, length: length)
        },
        onSnapshot: snapshotHandler,
        onTrain: { @Sendable metrics in
            accumulator.recordMetrics(metrics)
        },
        onBufferAllocated: onBufferAllocated,
        onPhase: { @Sendable phase in
            accumulator.recordPhase(phase)
            await onFlush()
        }
    )
}

func bufferCapMessage(_ info: ReplayBufferAllocationInfo) -> String {
    "Replay buffer reduced from \(info.requested) to \(info.effective) for this device."
}
