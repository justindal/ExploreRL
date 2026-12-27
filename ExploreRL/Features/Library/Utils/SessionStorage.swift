//
//  SessionStorage.swift
//  ExploreRL
//

import Foundation
import Synchronization

nonisolated final class SessionStorage: Sendable {

    static let shared = SessionStorage(
        root: .documentsDirectory.appending(path: "ExploreRL", directoryHint: .isDirectory))

    let root: URL
    let changes = Mutex(())
    private let changeHandler = Mutex<(@Sendable () -> Void)?>(nil)
    private let launchID = UUID().uuidString

    init(root: URL) {
        self.root = root
    }

    var sessionsDirectory: URL {
        root.appending(path: "Sessions", directoryHint: .isDirectory)
    }

    private var allStagingDirectory: URL {
        root.appending(path: ".Staging", directoryHint: .isDirectory)
    }

    private var stagingDirectory: URL {
        allStagingDirectory.appending(path: launchID, directoryHint: .isDirectory)
    }

    func folder(for id: UUID) -> SessionFolder {
        SessionFolder(
            url: sessionsDirectory.appending(path: id.uuidString, directoryHint: .isDirectory))
    }

    func checkpointDirectory(for id: UUID) -> URL {
        folder(for: id).checkpoint
    }

    func delete(sessionID: UUID) throws {
        try delete(folder(for: sessionID))
    }

    func delete(_ folder: SessionFolder) throws {
        try changes.withLock { _ in
            guard folder.url.fileExists else { return }
            try noteDeletion(of: folder)
            try FileManager.default.removeItem(at: folder.url)
        }
        reportChange()
    }

    func deleteAll() throws {
        try changes.withLock { _ in
            guard sessionsDirectory.fileExists else { return }
            for folder in savedFolders() { try noteDeletion(of: folder) }
            try FileManager.default.removeItem(at: sessionsDirectory)
        }
        reportChange()
    }

    /// Calls `handler` after every change to the saved agents, on the thread that made it.
    func onChange(_ handler: (@Sendable () -> Void)?) {
        changeHandler.withLock { $0 = handler }
    }

    func reportChange() {
        changeHandler.withLock { $0 }?()
    }

    func makeLearningVersions() -> LearningVersions {
        LearningVersions(temporaryDirectory: newStagingURL())
    }

    func makeRunCheckpoints() -> RunCheckpoints {
        RunCheckpoints(temporaryDirectory: newStagingURL())
    }

    private func newStagingURL() -> URL {
        stagingDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    }

    func makeStagingDirectory() throws -> URL {
        let url = newStagingURL()
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    func withStagingDirectory<Result>(_ body: (URL) throws -> Result) throws -> Result {
        let url = try makeStagingDirectory()
        defer { try? FileManager.default.removeItem(at: url) }
        return try body(url)
    }

    func removeLeftoverStaging() {
        let fm = FileManager.default
        let leftovers = (try? fm.contentsOfDirectory(atPath: allStagingDirectory.path)) ?? []
        for name in leftovers where name != launchID {
            try? fm.removeItem(at: allStagingDirectory.appending(path: name))
        }
    }
}
