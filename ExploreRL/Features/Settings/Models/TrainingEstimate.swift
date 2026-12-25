import Foundation

struct TrainingEstimate: Identifiable, Equatable {
    let environmentID: String
    let title: String
    let steps: Int
    let duration: TimeInterval
    let isMeasured: Bool

    var id: String { environmentID }

    var detail: String {
        "DQN, \(steps.formatted()) steps\(isMeasured ? "" : ", estimate")"
    }

    static func all(from speed: TrainingSpeed) -> [TrainingEstimate] {
        environments.map { environment in
            let config = EnvironmentDefaults.config(for: environment.id)
            return TrainingEstimate(
                environmentID: environment.id, title: environment.title,
                steps: config.totalTimesteps, duration: speed.duration(of: config),
                isMeasured: environment.id == TrainingSpeed.measuredEnvironmentID)
        }
    }

    private static let environments = [
        (id: "CartPole", title: "Cart Pole"),
        (id: "MountainCar", title: "Mountain Car"),
        (id: "Acrobot", title: "Acrobot"),
        (id: "LunarLander", title: "Lunar Lander"),
    ]
}

extension TimeInterval {
    var roughDuration: String {
        guard isFinite, self < 1e9 else { return "—" }
        if self < 60 { return "under 1 min" }
        let minutes = Int((self / 60).rounded())
        return Duration.seconds(minutes * 60).formatted(
            .units(allowed: [.hours, .minutes], width: .abbreviated))
    }
}
