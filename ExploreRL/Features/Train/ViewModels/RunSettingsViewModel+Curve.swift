import Foundation
import Gymnazo

extension RunSettingsViewModel {
    func curve(for sheet: RunSettingsSheet) -> SettingCurve? {
        switch sheet {
        case .topic(.exploration): .exploration(for: config)
        case .topic(.learningRate): learningRateCurve
        default: nil
        }
    }

    private var learningRateCurve: SettingCurve? {
        guard !config.algorithm.isTabular else { return nil }
        let accessor = HyperparameterAccessor(config: config)
        let name = accessor.stringValue(for: "learningRateSchedule")
        let warmsUp = accessor.boolValue(for: "warmupEnabled")
        guard name != "constant" || warmsUp else { return nil }
        let number = { (id: String) in Double(accessor.floatValue(for: id)) }
        let schedule = train.learningRateSchedule(
            schedule: name, initial: number("learningRate"), final: number("learningRateFinal"),
            decayRate: number("learningRateDecayRate"), minValue: number("learningRateMinValue"),
            milestones: train.parseMilestones(accessor.stringValue(for: "learningRateMilestones")),
            gamma: number("learningRateGamma"), warmupEnabled: warmsUp,
            warmupFraction: accessor.doubleValue(for: "warmupFraction"),
            warmupInitial: number("warmupInitialValue"))
        return .learningRate(steps: config.totalTimesteps) { progress in
            Double(schedule.value(at: 1 - progress))
        }
    }
}
