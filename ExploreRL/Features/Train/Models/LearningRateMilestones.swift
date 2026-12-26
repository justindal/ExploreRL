import Foundation

enum LearningRateMilestones {
    static func parse(_ raw: String) -> [Double] {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return [0.5, 0.75] }
        let parts = trimmed.split { char in
            char == "," || char == " " || char == "\n" || char == "\t"
                || char == ";"
        }
        let values = parts.compactMap { Double($0) }.filter { $0 > 0 && $0 < 1 }
        return values.isEmpty ? [0.5, 0.75] : values
    }
}
