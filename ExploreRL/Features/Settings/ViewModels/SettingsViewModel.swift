import Foundation

#if os(macOS)
    import AppKit
#endif

@MainActor
@Observable
final class SettingsViewModel {
    var deleteAllError: String?
    var deletedSessionsCount: Int?
    var transferError: String?
    var lastImportedCount: Int?
    var exportError: String?
    private(set) var isExporting = false
    private(set) var exportURL: URL?
    private(set) var sessionCount = 0
    private(set) var recentRunCount = 0
    private(set) var savedPosters: [EnvironmentPoster] = []

    private(set) var deviceInfo = DeviceInfo()
    let systemCheck = SystemCheckViewModel()
    let exploreRLInfoURL = URL(string: "https://www.justindaludado.com/explorerl")

    private let storage = SessionStorage.shared

    var hasSessions: Bool { sessionCount > 0 }

    var canDelete: Bool { hasSessions || recentRunCount > 0 }

    var canExport: Bool { hasSessions && !isExporting }

    var condition: DeviceCondition {
        DeviceCondition(info: deviceInfo, device: DeviceKind.current.rawValue)
    }

    var slowdowns: [Slowdown] {
        Slowdown.current(info: deviceInfo, device: .current)
    }

    var lessonsTitle: String {
        DeviceKind.current == .phone ? "Show Learn on Home" : "Show Explore"
    }

    var appVersion: String {
        AppRelease.version ?? "—"
    }

    func refreshSessionCount() {
        let listing = storage.listing()
        sessionCount = listing.count
        recentRunCount = listing.recentRuns.count
        savedPosters = listing.sessions.reduce(into: []) { posters, session in
            let poster = EnvironmentPoster(environmentID: session.environmentID)
            if !posters.contains(poster) { posters.append(poster) }
        }
    }

    func deleteAllSavedAgents() {
        do {
            let listing = storage.listing()
            let count = listing.count + listing.recentRuns.count
            try storage.deleteAll()
            storage.invalidateExportCache()
            deleteAllError = nil
            deletedSessionsCount = count
            refreshSessionCount()
        } catch {
            deletedSessionsCount = nil
            deleteAllError = error.localizedDescription
        }
    }

    func importSessions(from urls: [URL]) {
        defer {
            storage.invalidateExportCache()
            refreshSessionCount()
        }
        do {
            var imported = 0
            for url in urls {
                let didAccess = url.startAccessingSecurityScopedResource()
                defer { if didAccess { url.stopAccessingSecurityScopedResource() } }
                imported += try storage.importSessions(from: url)
            }
            transferError = nil
            lastImportedCount = imported
        } catch {
            lastImportedCount = nil
            transferError = error.localizedDescription
        }
    }

    func openAppFiles() {
        #if os(macOS)
            let url = storage.sessionsDirectory
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            NSWorkspace.shared.open(url)
        #endif
    }

    func exportAllSessions() async {
        guard !isExporting else { return }
        isExporting = true
        exportURL = nil
        exportError = nil
        do {
            let url = try await storage.exportAllSessions()
            exportURL = url
        } catch {
            exportError = error.localizedDescription
        }
        isExporting = false
    }

    func clearExportURL() {
        exportURL = nil
    }

    func loadDeviceInfo(includesMLX: Bool = true) {
        deviceInfo = .current(includesMLX: includesMLX)
    }
}
