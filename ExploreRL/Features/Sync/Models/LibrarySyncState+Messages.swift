import Foundation

extension LibrarySyncState {
    /// What went wrong and what to do about it, or `nil` when sync works or is off.
    var problem: String? {
        switch status {
        case .off, .working, .upToDate: nil
        case .signedOut: "Sign in to iCloud on this \(device) to sync your agents."
        case .otherAccount:
            "A different iCloud account is signed in, so sync is paused. Your agents are safe on this \(device)."
        case .iCloudFull:
            "Your iCloud storage is full. \(waitingAgents) only on this \(device)."
        case .copiesDeleted:
            "Your agents were deleted from iCloud, so sync is off. They're still on this \(device)."
        case .failed: "Some agents couldn't sync. They're safe on this \(device)."
        }
    }

    /// Whether syncing again could fix the problem.
    var canTryAgain: Bool {
        switch status {
        case .iCloudFull, .failed: true
        default: false
        }
    }

    /// One line for Settings.
    func summary(isOn: Bool, now: Date = .now) -> String {
        guard isOn else { return "Off, so agents stay on this \(device)" }
        switch status {
        case .off, .working: return "Syncing…"
        case .upToDate:
            guard let lastSynced, now.timeIntervalSince(lastSynced) >= 60 else { return "Up to date" }
            return "Synced \(lastSynced.formatted(.relative(presentation: .named)))"
        case .signedOut: return "Waiting for you to sign in to iCloud"
        case .otherAccount: return "Paused for a different iCloud account"
        case .iCloudFull: return "Your iCloud storage is full"
        case .copiesDeleted: return "Your agents were deleted from iCloud"
        case .failed: return "Some agents couldn't sync"
        }
    }

    private var device: String { DeviceKind.current.rawValue }

    private var waitingAgents: String {
        switch notUploaded.count {
        case 0: "New changes are"
        case 1: "1 agent has changes that are"
        default: "\(notUploaded.count.formatted()) agents have changes that are"
        }
    }
}
