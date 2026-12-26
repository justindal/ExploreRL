import Foundation

/// A setting's value as text, and the value to compare it by.
struct SettingText: Equatable {
    let text: String
    let exact: String

    static func == (first: Self, second: Self) -> Bool { first.exact == second.exact }
}

extension SettingText {
    init(_ text: String) {
        self.init(text: text, exact: text)
    }

    init(_ definition: HyperparameterDefinition, config: TrainingConfig) {
        switch HyperparameterAccessor(config: config).value(for: definition) {
        case .number(let value):
            self.init(value, style: RunSettingControl(definition, config: config).numberStyle)
        case .float(let value):
            self.init(Double(decimal: value))
        case .whole(let value):
            self.init(Double(value))
        case .flag(let value):
            self.init(isOn: value)
        case .text(let value):
            let isChoice = if case .string(_, .some) = definition.type { true } else { false }
            self.init(
                text: isChoice
                    ? RunSettingControl.optionTitle(value)
                    : value.replacing(",", with: definition.id.hasSuffix("etArch") ? " × " : ", "),
                exact: value)
        }
    }

    init(_ value: SettingValue, definition: SettingDefinition?) {
        switch value {
        case .bool(let value):
            self.init(isOn: value)
        case .float(let value):
            self.init(
                Double(decimal: value),
                style: definition.map(RunSettingControl.init)?.numberStyle ?? .plain)
        case .int(let value):
            self.init(Double(value))
        case .string(let value):
            let value = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if value.isEmpty {
                self.init(definition?.id == "seed" ? "Random" : "None")
            } else {
                self.init(
                    text: definition?.options == nil ? value : RunSettingControl.optionTitle(value),
                    exact: value)
            }
        }
    }

    private init(isOn: Bool) {
        self.init(isOn ? "On" : "Off")
    }

    private init(_ value: Double, style: SettingNumberStyle = .plain) {
        let text =
            if case .shareOfRun = style {
                "\(SettingNumberStyle.percent.text(value)) of the run"
            } else {
                style.text(value)
            }
        self.init(text: text, exact: String(value))
    }
}

extension RunSettingControl {
    fileprivate var numberStyle: SettingNumberStyle {
        if case .number(let format) = kind { format.style } else { .plain }
    }
}
