import Foundation
import Gymnazo

extension EnvSpec {
    var title: String { displayName ?? name }

    var isVersioned: Bool {
        id.range(of: "-v[0-9]+$", options: .regularExpression) != nil
    }
}

extension [EnvSpec] {
    var groupedByCategory: [EnvSpec] {
        EnvCategory.allCases.flatMap { category in
            filter { ($0.category ?? .other) == category }
        }
    }

    var withoutVersionAliases: [EnvSpec] {
        let baseTitles = Set(filter { !$0.isVersioned }.map(\.title))
        return filter { !$0.isVersioned || !baseTitles.contains($0.title) }
    }
}
