import Foundation

extension TrainViewModel {
    func stageContent(for id: String, besideSettings: Bool) -> TrainingStageContent {
        guard trainingState(for: id).hasHistory else { return .picture }
        guard trainingConfig(for: id).renderDuringTraining else { return .charts }
        return besideSettings ? .pictureAndCharts : .picture
    }

    func canChangeLiveView(for id: String) -> Bool {
        !snapshottingEnvs.contains(id) && !isResetting(id: id)
    }

    func changeLiveView(for id: String, _ change: (inout TrainingConfig) -> Void) {
        guard canChangeLiveView(for: id) else { return }
        var config = trainingConfig(for: id)
        var changed = config
        change(&changed)
        config.renderDuringTraining = changed.renderDuringTraining
        config.renderFPS = changed.renderFPS
        guard config != trainingConfig(for: id) else { return }
        trainingConfigs[id] = config
        syncLiveView(for: id)
        trainingTimings[id]?.markSpeed(atStep: trainingState(for: id).currentTimestep)
    }

    func liveView(for id: String) -> LiveViewState {
        if let state = liveViews[id] { return state }
        let state = LiveViewState()
        liveViews[id] = state
        syncLiveView(for: id)
        return state
    }

    func syncLiveView(for id: String) {
        let config = trainingConfig(for: id)
        liveViews[id]?.update(isOn: config.renderDuringTraining, speed: config.renderFPS)
    }
}
