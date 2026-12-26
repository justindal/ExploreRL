import Foundation

nonisolated enum SessionName {
    static func suggested(for title: String, existing: [String]) -> String {
        let taken = Set(existing.map { $0.lowercased() })
        guard taken.contains(title.lowercased()) else { return title }
        var number = 2
        while taken.contains("\(title) \(number)".lowercased()) {
            number += 1
        }
        return "\(title) \(number)"
    }
}
