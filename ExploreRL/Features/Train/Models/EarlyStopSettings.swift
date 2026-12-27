import Foundation

/// The conditions that end a run before its last step. Any one of them is enough.
nonisolated struct EarlyStopSettings: Equatable, Codable, Sendable {
    var stopsAtGoal = false
    /// The average reward to stop at, or `nil` for the reward that solves the environment.
    var goal: Double?
    var stopsWithoutProgress = false
    /// How long the run may go without a better average, as a share of its steps.
    var patience = 0.25
    var stopsAfterTime = false
    var minutes = 30

    var isOn: Bool { stopsAtGoal || stopsWithoutProgress || stopsAfterTime }

    func patienceSteps(totalTimesteps: Int) -> Int {
        max(1, Int((Double(totalTimesteps) * patience).rounded()))
    }
}

extension EarlyStopSettings {
    func summary(environmentGoal: Double?) -> String {
        let conditions = [
            stopsAtGoal ? (goal ?? environmentGoal).map { "At \($0.rewardText)" } ?? "No goal set" : nil,
            stopsWithoutProgress ? "No progress" : nil,
            stopsAfterTime ? SettingNumberStyle.minutes.text(Double(minutes)) : nil,
        ].compactMap(\.self)
        return switch conditions.count {
        case 0: "Off"
        case 1: conditions[0]
        default: "\(conditions.count) conditions"
        }
    }

    /// Every condition in a few words, to compare two runs by.
    var details: String {
        let conditions = [
            stopsAtGoal ? goal.map { "At \(SettingNumberStyle.plain.text($0))" } ?? "When solved" : nil,
            stopsWithoutProgress
                ? "\(SettingNumberStyle.percent.text(patience)) without progress" : nil,
            stopsAfterTime ? SettingNumberStyle.minutes.text(Double(minutes)) : nil,
        ].compactMap(\.self)
        return conditions.isEmpty ? "Off" : conditions.joined(separator: ", ")
    }
}
