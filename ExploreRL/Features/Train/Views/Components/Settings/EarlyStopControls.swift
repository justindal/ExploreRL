import SwiftUI

struct EarlyStopControls: View {
    let settings: EarlyStopSettings
    let totalTimesteps: Int
    let environmentGoal: Double?
    let onChange: ((inout EarlyStopSettings) -> Void) -> Void

    private static let defaults = EarlyStopSettings()

    var body: some View {
        VStack(spacing: 14) {
            SettingsRowGroup {
                SettingFlagRow(
                    title: "At a reward goal",
                    detail: "When the last \(SolvedRule.episodes) episodes reach this average.",
                    isOn: isOn(\.stopsAtGoal))
                if settings.stopsAtGoal { goal }
            }
            .runSettingsCard()
            SettingsRowGroup {
                SettingFlagRow(
                    title: "When it stops improving",
                    detail: "When the average hasn't beaten its best for a while. Checkpoints can keep that best point.",
                    isOn: isOn(\.stopsWithoutProgress))
                if settings.stopsWithoutProgress { patience }
            }
            .runSettingsCard()
            SettingsRowGroup {
                SettingFlagRow(
                    title: "After a set time", detail: "Counts only the time spent training.",
                    isOn: isOn(\.stopsAfterTime))
                if settings.stopsAfterTime { time }
            }
            .runSettingsCard()
        }
        .animation(.snappy(duration: 0.25), value: settings.stopsAtGoal)
        .animation(.snappy(duration: 0.25), value: settings.stopsWithoutProgress)
        .animation(.snappy(duration: 0.25), value: settings.stopsAfterTime)
    }

    private var goal: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Text("Average reward")
                    .foregroundStyle(AppColor.ink)
                    .layoutPriority(1)
                SettingNumberField(
                    title: "Average reward", value: settings.goal ?? environmentGoal,
                    prompt: "Enter a number"
                ) { value in
                    onChange { $0.goal = value == environmentGoal ? nil : value }
                }
                .fontWeight(settings.goal == nil ? .regular : .semibold)
                .foregroundStyle(settings.goal == nil ? AppColor.secondaryInk : AppColor.brand)
            }
            SettingDetail(text: goalDetail)
        }
        .padding(.vertical, 14)
    }

    private var goalDetail: String {
        guard let environmentGoal else {
            return settings.goal == nil
                ? "This environment has no goal of its own, so this only works once you enter one."
                : "This environment has no goal of its own."
        }
        return "This environment is solved at \(environmentGoal.rewardText)."
    }

    private var patience: some View {
        SettingNumberRow(
            title: "Without a better average", detail: nil,
            format: .init(
                sliderRange: 0.05...0.5, limits: 0.01...1, scale: .linear(step: 0.05),
                style: .shareOfRun(steps: totalTimesteps), isWhole: false),
            value: settings.patience, isChanged: settings.patience != Self.defaults.patience
        ) { value in
            onChange { $0.patience = min(max(value, 0.01), 1) }
        }
    }

    private var time: some View {
        SettingNumberRow(
            title: "Training time", detail: nil,
            format: .init(
                sliderRange: 5...180, limits: 1...10_000, scale: .linear(step: 5),
                style: .minutes, isWhole: true),
            value: Double(settings.minutes), isChanged: settings.minutes != Self.defaults.minutes
        ) { value in
            onChange { $0.minutes = Int(min(max(value, 1), 10_000).rounded()) }
        }
    }

    private func isOn(_ condition: WritableKeyPath<EarlyStopSettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { settings[keyPath: condition] },
            set: { value in onChange { $0[keyPath: condition] = value } })
    }
}
