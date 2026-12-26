import Foundation

struct RunSettingControl {
    enum Kind {
        case number(NumberFormat)
        case toggle
        case choice([String])
        case text(prompt: String)
    }

    struct NumberFormat {
        let sliderRange: ClosedRange<Double>?
        let limits: ClosedRange<Double>?
        let scale: SettingScale
        let style: SettingNumberStyle
        let isWhole: Bool

        func limited(_ value: Double) -> Double {
            let value = isWhole ? value.rounded() : value
            guard let limits else { return value }
            return min(max(value, limits.lowerBound), limits.upperBound)
        }

        func sliderRange(including value: Double) -> ClosedRange<Double>? {
            guard let sliderRange else { return nil }
            return min(sliderRange.lowerBound, value)...max(sliderRange.upperBound, value)
        }
    }

    let title: String
    let detail: String?
    let kind: Kind

    static func optionTitle(_ option: String) -> String {
        optionTitles[option] ?? option.prefix(1).uppercased() + option.dropFirst()
    }

    private static let optionTitles = [
        "fixed": "Fixed count",
        "asCollectedSteps": "Match collected steps",
        "relu": "ReLU",
        "ou": "Ornstein-Uhlenbeck",
        "step": "Step",
        "none": "Off",
    ]
}

extension RunSettingControl {
    init(_ definition: HyperparameterDefinition, config: TrainingConfig) {
        title = RunSettingTitles.title(for: definition, config: config)
        detail = RunSettingTitles.explainsItself(definition.id) ? nil : definition.description
        switch definition.type {
        case .double(_, let range, let step):
            kind = .number(
                NumberFormat(
                    sliderRange: definition.id == "gamma"
                        ? max(0.8, range?.lowerBound ?? 0)...1 : range,
                    limits: range,
                    scale: Self.scale(
                        for: definition.id, step: definition.id == "gamma" ? 0.001 : step),
                    style: Self.style(for: definition.id, config: config), isWhole: false))
        case .float(_, let range, _):
            kind = .number(
                NumberFormat(
                    sliderRange: range.map { Double(decimal: $0.lowerBound)...Double(decimal: $0.upperBound) },
                    limits: nil, scale: Self.scale(for: definition.id, step: nil),
                    style: .plain, isWhole: false))
        case .int(_, let range):
            kind = .number(
                NumberFormat(
                    sliderRange: range.map { Double($0.lowerBound)...Double($0.upperBound) },
                    limits: -1...1_000_000_000, scale: Self.scale(for: definition.id, step: 1),
                    style: .plain, isWhole: true))
        case .bool:
            kind = .toggle
        case .string(_, let options):
            kind = options.map(Kind.choice)
                ?? .text(prompt: definition.id == "learningRateMilestones" ? "0.5, 0.75" : "64, 64")
        }
    }

    init(_ definition: SettingDefinition) {
        title = definition.label
        detail = definition.description
        let range = definition.range.map {
            Double(decimal: $0.lowerBound)...Double(decimal: $0.upperBound)
        }
        switch definition.defaultValue {
        case .bool:
            kind = .toggle
        case .float:
            let shares: Set<String> = ["success_rate", "hole_probability", "lap_complete_percent"]
            kind = .number(
                NumberFormat(
                    sliderRange: range, limits: range, scale: .linear(step: nil),
                    style: shares.contains(definition.id) ? .percent : .plain, isWhole: false))
        case .int:
            kind = .number(
                NumberFormat(
                    sliderRange: range, limits: range, scale: .linear(step: 1), style: .plain,
                    isWhole: true))
        case .string:
            kind = definition.options.map(Kind.choice)
                ?? .text(prompt: definition.id == "custom_map" ? "Random map" : "Random")
        }
    }

    static func seed(title: String, detail: String) -> RunSettingControl {
        RunSettingControl(title: title, detail: detail, kind: .text(prompt: "Random"))
    }

    private static func scale(for id: String, step: Double?) -> SettingScale {
        switch id {
        case "batchSize", "nSteps":
            .doubling
        case "learningRate", "bufferSize", "learningStarts", "trainFrequency", "gradientSteps",
            "targetUpdateInterval", "ouDt", "autoEntropyInit", "optimizerEps",
            "optimizerActorEps", "optimizerCriticEps", "optimizerEntropyEps":
            .logarithmic
        default:
            .linear(step: step)
        }
    }

    private static func style(for id: String, config: TrainingConfig) -> SettingNumberStyle {
        switch id {
        case "epsilon", "minEpsilon", "explorationInitialEps", "explorationFinalEps":
            .percent
        case "explorationFraction", "warmupFraction":
            .shareOfRun(steps: config.totalTimesteps)
        default:
            .plain
        }
    }
}
