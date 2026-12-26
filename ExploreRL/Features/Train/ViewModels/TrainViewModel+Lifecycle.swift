import Foundation
import Gymnazo

extension TrainViewModel {
    func setTrainingActive(_ isActive: Bool) {
        isTrainingActive = isActive
        if isActive {
            moveTraining(to: .gpu)
            if let id = trainingTasks.keys.first { beginBackgroundTask(for: id) }
        } else if canTrainInBackground {
            moveTraining(to: .cpu)
        } else {
            pauseAllTraining(message: "Paused when the app became inactive. Resume to continue.")
        }
        if !isActive { requestSaveTime() }
    }

    func pauseAllTraining(message: String) {
        for (id, task) in trainingTasks {
            trainingTimings[id]?.pause(at: .now)
            updateTrainingState(for: id) {
                $0.status = .paused
                $0.statusMessage = message
            }
            task.cancel()
        }
    }

    func moveTraining(to device: TrainingDevice) {
        guard device != trainingDevice else { return }
        trainingDevice = device
        for segment in trainingSegments.values {
            segment.cancel()
        }
    }

    func runName(for id: String) -> String {
        env(for: id)?.spec?.displayName ?? id
    }

    func runDetail(for id: String) -> String {
        let state = trainingState(for: id)
        switch state.status {
        case .training: break
        case .paused: return "Paused"
        case .completed: return "Completed"
        case .failed: return "Failed"
        case .idle: return "Ready"
        }
        if isSettingUp(id) { return runHeadline(for: id) }
        guard let eta = estimatedTimeLeft(for: id) else { return "Starting…" }
        let rate = trainingSpeed(for: id)
        return "\(formatTime(eta)) left · \(Int(rate.rounded()).formatted())/min"
    }

    func trainingSpeed(for id: String) -> Double {
        let step = trainingState(for: id).currentTimestep
        if let recent = trainingTimings[id]?.recentPace(atStep: step, now: .now) {
            return stepsPerMin(timesteps: recent.steps, elapsed: recent.elapsed)
        }
        return stepsPerMin(
            timesteps: timedTrainingSteps(for: id), elapsed: activeTrainingElapsed(for: id))
    }

    func estimatedTimeLeft(for id: String) -> TimeInterval? {
        etaSeconds(
            stepsPerMinute: trainingSpeed(for: id),
            currentTimestep: trainingState(for: id).currentTimestep,
            totalTimesteps: trainingConfig(for: id).totalTimesteps
        )
    }

    func isCompiling(_ id: String) -> Bool {
        trainingState(for: id).status == .training && trainingPhases[id] == .compiling
    }

    func isSettingUp(_ id: String) -> Bool {
        isCompiling(id)
            || (trainingState(for: id).status == .training && trainingPhases[id] == .preparing)
    }

    func runHeadline(for id: String) -> String {
        switch trainingState(for: id).status {
        case .idle: "Ready"
        case .paused: "Paused"
        case .completed: "Finished"
        case .failed: "Stopped"
        case .training where isCompiling(id): "Compiling…"
        case .training where isSettingUp(id): "Starting…"
        case .training: estimatedTimeLeft(for: id).map(formatTimeLeft) ?? "Starting…"
        }
    }

    func runActivity(for id: String) -> String {
        let state = trainingState(for: id)
        let episode = state.episodeCount.formatted()
        switch state.status {
        case .idle: return "Ready to train"
        case .paused: return "Paused at episode \(episode)"
        case .completed: return "Finished after \(episode) episodes"
        case .failed: return "Stopped by an error"
        case .training: break
        }
        switch trainingPhases[id] {
        case .preparing: return "Getting ready"
        case .compiling: return "Compiling the model"
        case _ where isRefilling(id): return "Refilling its memory"
        default: return "Learning, episode \((state.episodeCount + 1).formatted())"
        }
    }

    func bestReward(for id: String) -> Double? {
        [trainingState(for: id).rewardHistory.max(), savedBestRewards[id]].compactMap(\.self).max()
    }

    func bestRewardSummary(for id: String) -> String {
        guard let reward = bestReward(for: id) else { return "Not trained yet" }
        return "Best \(reward.formatted(.number.precision(.fractionLength(0...1))))"
    }

    func refreshSavedBestRewards() {
        savedBestRewards = storage.listSessions().reduce(into: [:]) { best, session in
            guard let reward = session.results.bestReward else { return }
            best[session.environmentID] = max(best[session.environmentID] ?? reward, reward)
        }
    }
}
