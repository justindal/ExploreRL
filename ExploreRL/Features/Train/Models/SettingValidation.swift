import Foundation

enum SettingValidation {
    static func message(for id: String, text: String) -> String? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch id {
        case "netArch", "criticNetArch":
            return layers(text) ? nil : "Use layer sizes separated by commas, such as 64, 64."
        case "learningRateMilestones":
            return milestones(text) ? nil : "Use values between 0 and 1, such as 0.5, 0.75."
        case "seed":
            return text.isEmpty || UInt64(text) != nil ? nil : "Use a whole number, or leave it empty."
        case "custom_map":
            return customMap(text)
        default:
            return nil
        }
    }

    private static func parts(of text: String) -> [Substring] {
        text.split { ", \n\t;".contains($0) }
    }

    private static func layers(_ text: String) -> Bool {
        let parts = parts(of: text)
        return !parts.isEmpty && parts.allSatisfy { Int($0).map { $0 > 0 } ?? false }
    }

    private static func milestones(_ text: String) -> Bool {
        let parts = parts(of: text)
        return !parts.isEmpty && parts.allSatisfy { Double($0).map { $0 > 0 && $0 < 1 } ?? false }
    }

    private static func customMap(_ text: String) -> String? {
        let rows = text
            .split { ",\n".contains($0) }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard let first = rows.first else { return nil }
        guard rows.allSatisfy({ $0.count == first.count }) else {
            return "All rows must have the same length."
        }
        let tiles = rows.joined()
        if let unknown = tiles.first(where: { !"SFHG".contains($0) }) {
            return "Invalid character '\(unknown)'. Use S, F, H, G."
        }
        if !tiles.contains("S") { return "The map needs a start tile (S)." }
        if !tiles.contains("G") { return "The map needs a goal tile (G)." }
        return nil
    }
}
