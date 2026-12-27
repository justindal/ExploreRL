import Foundation

enum SortOrder: String, CaseIterable, Identifiable {
    case dateDesc = "Newest first"
    case dateAsc = "Oldest first"
    case rewardDesc = "Best reward"
    case nameAsc = "Name"

    var id: String { rawValue }
}

enum AlgorithmFilter: String, CaseIterable, Identifiable {
    case qLearning = "Q-Learning"
    case sarsa = "SARSA"
    case dqn = "DQN"
    case ppo = "PPO"
    case sac = "SAC"
    case td3 = "TD3"

    var id: String { rawValue }
}

@Observable
final class LibraryViewModel {

    var sessions: [SavedSession] = []
    private(set) var recentRuns: [SavedSession] = []
    private(set) var unreadableSessions: [UnreadableSession] = []
    var deleteError: String?
    var renameError: String?
    var recentRunError: String?
    var transferError: String?
    var exportError: String?
    var lastImportedCount: Int?
    var sortOrder: SortOrder = .dateDesc
    var algorithmFilters: Set<AlgorithmFilter> = []

    let storage: SessionStorage

    init(storage: SessionStorage = .shared) {
        self.storage = storage
    }

    func loadSessions() {
        let listing = storage.listing()
        sessions = listing.sessions
        recentRuns = listing.recentRuns
        unreadableSessions = listing.unreadable
    }

    var hasCustomFilters: Bool { sortOrder != .dateDesc || !algorithmFilters.isEmpty }

    func resetFilters() {
        sortOrder = .dateDesc
        algorithmFilters = []
    }

    func agent(withID id: UUID) -> SavedSession? {
        (sessions + recentRuns).first { $0.id == id }
    }

    func comparisonCandidates(for agent: SavedSession) -> ComparisonCandidates {
        ComparisonCandidates(for: agent, saved: sessions, recentRuns: recentRuns)
    }

    func importSessions(from urls: [URL]) {
        defer {
            storage.invalidateExportCache()
            loadSessions()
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

    func delete(session: SavedSession) {
        do {
            try storage.delete(sessionID: session.id)
            storage.invalidateExportCache()
            sessions.removeAll { $0.id == session.id }
            recentRuns.removeAll { $0.id == session.id }
        } catch {
            deleteError = error.localizedDescription
        }
    }

    func delete(_ session: UnreadableSession) {
        do {
            try storage.delete(session.folder)
            storage.invalidateExportCache()
            unreadableSessions.removeAll { $0.id == session.id }
        } catch {
            deleteError = error.localizedDescription
        }
    }

    func deleteSessions(at offsets: IndexSet) {
        let toDelete = offsets.map { sessions[$0] }
        for session in toDelete {
            delete(session: session)
        }
    }

    func sortedAndFilteredSessions(matching query: String) -> [SavedSession] {
        let filtered = filter(sessions, matching: query)
        return sort(filtered)
    }

    func groupedSessions(matching query: String) -> [(envID: String, sessions: [SavedSession])] {
        let sorted = sortedAndFilteredSessions(matching: query)
        let grouped = Dictionary(grouping: sorted, by: \.environmentID)
        return grouped.keys.sorted().map { key in
            (envID: key, sessions: grouped[key] ?? [])
        }
    }

    func deleteSessions(withIDs ids: [UUID]) {
        let toDelete = sessions.filter { ids.contains($0.id) }
        for session in toDelete {
            delete(session: session)
        }
    }

    func rename(sessionID: UUID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            renameError = "Session name cannot be empty."
            return
        }
        guard let index = sessions.firstIndex(where: { $0.id == sessionID }) else {
            return
        }

        do {
            let updated = try storage.rename(sessionID, to: trimmed)
            storage.invalidateExportCache()
            sessions[index] = updated
            renameError = nil
        } catch {
            renameError = error.localizedDescription
        }
    }

    func exportSession(_ session: SavedSession) throws -> URL {
        try storage.exportSession(session)
    }

    func exportSession(_ session: UnreadableSession) throws -> URL {
        try storage.exportUnreadable(session)
    }

    func filter(_ list: [SavedSession], matching query: String) -> [SavedSession] {
        var result = list

        if !algorithmFilters.isEmpty {
            let selectedRawValues = Set(algorithmFilters.map { $0.rawValue })
            result = result.filter { selectedRawValues.contains($0.algorithmType.rawValue) }
        }

        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return result }
        let normalized = trimmed.lowercased()
        return result.filter { session in
            session.name.lowercased().contains(normalized)
                || session.environmentID.lowercased().contains(normalized)
                || session.algorithmType.rawValue.lowercased().contains(normalized)
        }
    }

    private func sort(_ list: [SavedSession]) -> [SavedSession] {
        switch sortOrder {
        case .dateDesc:
            return list.sorted { $0.savedAt > $1.savedAt }
        case .dateAsc:
            return list.sorted { $0.savedAt < $1.savedAt }
        case .rewardDesc:
            return list.sorted {
                ($0.results.meanReward ?? -.infinity)
                    > ($1.results.meanReward ?? -.infinity)
            }
        case .nameAsc:
            return list.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
        }
    }
}
