import Foundation

enum WorkspaceDestination: Hashable {
    case tab(AppTab)
    case environment(String)

    init(tab: AppTab, environmentID: String?) {
        if tab == .train, let environmentID {
            self = .environment(environmentID)
        } else {
            self = .tab(tab)
        }
    }

    init?(storageKey: String) {
        if storageKey.hasPrefix(Self.environmentPrefix) {
            self = .environment(String(storageKey.dropFirst(Self.environmentPrefix.count)))
        } else if let tab = AppTab(rawValue: storageKey.capitalized) {
            self = .tab(tab)
        } else {
            return nil
        }
    }

    var storageKey: String {
        switch self {
        case .tab(let tab): tab.rawValue.lowercased()
        case .environment(let id): Self.environmentPrefix + id
        }
    }

    var tab: AppTab {
        switch self {
        case .tab(let tab): tab
        case .environment: .train
        }
    }

    var environmentID: String? {
        if case .environment(let id) = self { id } else { nil }
    }

    private static let environmentPrefix = "train:"
}
