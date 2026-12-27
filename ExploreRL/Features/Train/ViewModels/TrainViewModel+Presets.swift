import Foundation

extension TrainViewModel {
    func hasRun(for id: String) -> Bool {
        trainingTasks[id] != nil || trainingState(for: id).currentTimestep > 0
            || openingSessions[id] != nil
    }

    /// Clears the environment's run and sets up a new one with the preset.
    func startOver(with preset: EnvironmentPreset) async throws {
        let id = preset.environmentID
        guard !isResetting(id: id), !snapshottingEnvs.contains(id), openingSessions[id] == nil
        else { throw PresetError.runIsBusy }
        if hasRun(for: id) || hasAlgorithm(for: id) { await resetTraining(for: id) }
        updateTrainingConfig(for: id) { $0 = preset.config.keepingViewOptions(of: $0) }
        syncLiveView(for: id)
        envSettings[id] = preset.completeSettings
        invalidSettingsEnvs.remove(id)
        unappliedSettingsEnvs.remove(id)
        if env(for: id) != nil { await reloadEnv(id: id) }
    }

    /// Lets the next run draw a new random map instead of using the last one again.
    func forgetRandomMap(for id: String) {
        envSettings[id]?["_generated_desc"] = nil
    }
}
