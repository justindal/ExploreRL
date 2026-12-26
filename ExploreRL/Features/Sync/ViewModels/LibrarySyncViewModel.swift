import Foundation

@Observable
final class LibrarySyncViewModel {
    private(set) var state = LibrarySyncState()
    private(set) var isOn: Bool
    private(set) var hasAnsweredInvite: Bool
    /// Whether iCloud may still hold agents that this device sent, even with sync off.
    private(set) var mayHaveCopies: Bool
    private(set) var isDeletingCopies = false
    var deleteError: String?

    private let defaults: UserDefaults
    private let sync: LibrarySync
    private var updates: Task<Void, Never>?
    private var lastRefresh = Date.distantPast

    init(storage: SessionStorage = .shared, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isOn = defaults.bool(forKey: AppPreferenceKeys.syncsLibrary)
        mayHaveCopies = defaults.bool(forKey: AppPreferenceKeys.hasSyncedLibrary)
        hasAnsweredInvite = defaults.bool(forKey: AppPreferenceKeys.hasAnsweredSyncInvite)
        sync = LibrarySync(storage: storage, deviceName: DeviceKind.current.rawValue)
    }

    var showsInvite: Bool { !isOn && !hasAnsweredInvite && state.status != .copiesDeleted }

    /// Starts syncing if it is on. Later calls do nothing.
    func start() {
        guard updates == nil else { return }
        updates = Task {
            if isOn { await sync.start() }
            for await state in sync.states {
                self.state = state
                if state.status == .copiesDeleted {
                    setOn(false)
                    setMayHaveCopies(false)
                }
            }
        }
    }

    func turnOn() async {
        answerInvite()
        guard !isOn else { return }
        setOn(true)
        setMayHaveCopies(true)
        await sync.start()
    }

    func turnOff() async {
        guard isOn else { return }
        setOn(false)
        await sync.stop()
    }

    func answerInvite() {
        hasAnsweredInvite = true
        defaults.set(true, forKey: AppPreferenceKeys.hasAnsweredSyncInvite)
    }

    /// Syncs right away. Does nothing while sync is off or before `start()`.
    func refresh() async {
        guard isOn, updates != nil else { return }
        lastRefresh = .now
        await sync.syncNow()
    }

    /// Syncs when the app becomes active, unless it just did.
    func refreshIfNeeded() async {
        guard lastRefresh.timeIntervalSinceNow < -60 else { return }
        await refresh()
    }

    func useCurrentAccount() async {
        await sync.useCurrentAccount()
    }

    func deleteCopies() async {
        isDeletingCopies = true
        defer { isDeletingCopies = false }
        do {
            try await sync.deleteCopies()
            setOn(false)
            setMayHaveCopies(false)
        } catch {
            deleteError = error.localizedDescription
        }
    }

    private func setMayHaveCopies(_ mayHaveCopies: Bool) {
        self.mayHaveCopies = mayHaveCopies
        defaults.set(mayHaveCopies, forKey: AppPreferenceKeys.hasSyncedLibrary)
    }

    private func setOn(_ isOn: Bool) {
        self.isOn = isOn
        defaults.set(isOn, forKey: AppPreferenceKeys.syncsLibrary)
    }
}
