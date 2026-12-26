import Foundation

@Observable
final class LibrarySyncViewModel {
    private(set) var state = LibrarySyncState()

    private let defaults: UserDefaults
    private let sync: LibrarySync
    private var updates: Task<Void, Never>?

    init(storage: SessionStorage = .shared, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        sync = LibrarySync(storage: storage, deviceName: DeviceKind.current.rawValue)
    }

    private var isOn: Bool {
        get { defaults.bool(forKey: AppPreferenceKeys.syncsLibrary) }
        set { defaults.set(newValue, forKey: AppPreferenceKeys.syncsLibrary) }
    }

    /// Starts syncing if it is on. Later calls do nothing.
    func start() {
        guard updates == nil else { return }
        updates = Task {
            if isOn { await sync.start() }
            for await state in sync.states {
                self.state = state
                if state.status == .copiesDeleted { isOn = false }
            }
        }
    }

    /// Syncs right away, such as when the app opens. Does nothing while sync is off.
    func refresh() async {
        guard isOn else { return }
        await sync.syncNow()
    }
}
