struct SystemCheckHeadline: Equatable {
    let title: String
    let detail: String

    init(speed: TrainingSpeed?, isRunning: Bool, condition: DeviceCondition, device: DeviceKind) {
        if isRunning {
            title = "Training Cart Pole"
            detail = "This takes a few seconds"
        } else if let speed {
            title = "Cart Pole in \(speed.measuredDuration.roughDuration)"
            detail = condition.detail
        } else {
            title = "How fast is this \(device.rawValue)?"
            detail = "Train Cart Pole for a few seconds to find out"
        }
    }
}
