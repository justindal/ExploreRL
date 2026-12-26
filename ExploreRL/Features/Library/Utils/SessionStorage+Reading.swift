import Foundation

nonisolated extension SessionStorage {
    func listSessions() -> [SavedSession] {
        listing().sessions
    }

    func listing() -> SessionListing {
        var listing = SessionListing()
        for folder in savedFolders() {
            do {
                let session = try librarySession(in: folder)
                if session.origin == .autosaved {
                    listing.recentRuns.append(session)
                } else {
                    listing.sessions.append(session)
                }
            } catch {
                listing.unreadable.append(
                    UnreadableSession(
                        folder: folder, name: displayName(in: folder) ?? "Unnamed agent",
                        reason: SessionReadError(reading: error)))
            }
        }
        listing.sessions.sort { $0.savedAt > $1.savedAt }
        listing.recentRuns.sort { $0.modifiedAt > $1.modifiedAt }
        listing.unreadable.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return listing
    }

    func savedFolders() -> [SessionFolder] {
        let fm = FileManager.default
        let contents = try? fm.contentsOfDirectory(
            at: sessionsDirectory, includingPropertiesForKeys: [.isDirectoryKey],
            options: .skipsHiddenFiles)
        return (contents ?? []).filter { url in
            guard (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
            else { return false }
            return (try? fm.contentsOfDirectory(atPath: url.path).isEmpty) != true
        }
        .map(SessionFolder.init)
    }

    func librarySession(in folder: SessionFolder) throws -> SavedSession {
        var session = try session(in: folder)
        session.id = UUID(uuidString: folder.url.lastPathComponent) ?? session.id
        return session
    }

    func session(in folder: SessionFolder) throws -> SavedSession {
        var session = try savedDetails(in: folder)
        if EnvironmentVersion.recorded(in: session) == nil {
            session.environmentVersion = EnvironmentVersion.inferred(
                for: session.environmentID, hasOptimizerState: folder.optimizerState.fileExists)
        }
        return session
    }

    private func savedDetails(in folder: SessionFolder) throws -> SavedSession {
        guard folder.hasSummary else { return try document(in: folder).session }
        do {
            return try decode(SavedSession.self, from: folder.summary)
        } catch SessionReadError.newerVersion {
            throw SessionReadError.newerVersion
        } catch {
            guard let original = try? document(in: folder) else { throw error }
            return original.session
        }
    }

    func history(in folder: SessionFolder) throws -> TrainingHistory {
        guard folder.history.fileExists else {
            guard folder.hasDocument else { throw SessionReadError.damagedCharts }
            return try document(in: folder).history
        }
        do {
            return try TrainingHistory(data: Data(contentsOf: folder.history))
        } catch {
            guard let original = try? document(in: folder) else { throw error }
            return original.history
        }
    }

    @concurrent
    func loadHistory(for id: UUID) async throws -> TrainingHistory {
        try history(in: folder(for: id))
    }

    func document(in folder: SessionFolder) throws -> SessionDocument {
        guard folder.hasDocument else { throw SessionReadError.missingDetails }
        return try decode(SessionDocument.self, from: folder.document)
    }

    private func decode<Value: Decodable>(_ type: Value.Type, from url: URL) throws -> Value {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(type, from: Data(contentsOf: url))
    }

    private func displayName(in folder: SessionFolder) -> String? {
        struct Name: Decodable { let name: String }
        return [folder.summary, folder.document].lazy
            .compactMap { try? self.decode(Name.self, from: $0).name }
            .first { !$0.isEmpty }
    }
}
