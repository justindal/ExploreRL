import Foundation

enum SettingNumberStyle: Equatable {
    case plain
    case percent
    case shareOfRun(steps: Int)
    case minutes

    func text(_ value: Double) -> String {
        switch self {
        case .plain:
            if value != 0, abs(value) < 1e-6 { return Self.scientificText(value) }
            if value == value.rounded() { return value.formatted(.number.precision(.fractionLength(0))) }
            return value.formatted(.number.precision(.significantDigits(1...6)))
        case .percent:
            return value.formatted(.percent.precision(.fractionLength(0...2)))
        case .shareOfRun(let steps):
            return "\(Int((value * Double(steps)).rounded()).formatted()) steps"
        case .minutes:
            return "\(Int(value.rounded()).formatted()) min"
        }
    }

    private static func number(in text: String) -> Double? {
        let decimal = Locale.current.decimalSeparator ?? "."
        let grouping = Locale.current.groupingSeparator ?? ","
        let digits = text.trimmingPrefix("-")
            .replacing(grouping, with: "").replacing(decimal, with: "", maxReplacements: 1)
        guard !digits.isEmpty, digits.allSatisfy(\.isWholeNumber) else {
            return Double(text.replacing(decimal, with: "."))
        }
        return try? Double(text, format: .number, lenient: false)
    }

    func entryText(_ value: Double) -> String {
        let number: Double
        switch self {
        case .plain, .minutes: number = value
        case .percent: number = value * 100
        case .shareOfRun(let steps): number = (value * Double(steps)).rounded()
        }
        if number != 0, abs(number) < 1e-6 { return Self.scientificText(number) }
        return number.formatted(
            .number.grouping(.never).precision(.significantDigits(1...10)))
    }

    func value(of text: String) -> Double? {
        var text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch self {
        case .plain:
            break
        case .percent:
            text = text.replacing("%", with: "")
        case .shareOfRun:
            text = text.replacing("steps", with: "")
        case .minutes:
            text = text.replacing("min", with: "")
        }
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let number = Self.number(in: text), number.isFinite else { return nil }
        switch self {
        case .plain, .minutes: return number
        case .percent: return number / 100
        case .shareOfRun(let steps): return steps > 0 ? number / Double(steps) : nil
        }
    }
}

extension SettingNumberStyle {
    func alternateText(for text: String) -> String? {
        guard self == .plain, let value = value(of: text), value != 0 else { return nil }
        if text.localizedCaseInsensitiveContains("e") {
            return abs(value) < 1e-6 ? nil : self.text(value)
        }
        return abs(value) > 0.01 ? nil : Self.scientificText(value)
    }

    private static func scientificText(_ value: Double) -> String {
        value.formatted(
            .number.notation(.scientific).precision(.significantDigits(1...10))
                .locale(Locale(identifier: "en_US_POSIX"))
        )
        .replacing("E", with: "e")
        .replacing(".", with: Locale.current.decimalSeparator ?? ".")
    }
}

extension Double {
    init(decimal value: Float) {
        self = Double(String(value)) ?? Double(value)
    }
}
