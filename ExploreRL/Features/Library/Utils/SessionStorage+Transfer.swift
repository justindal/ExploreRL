import AppleArchive
import Foundation
import System
import UniformTypeIdentifiers

nonisolated extension SessionStorage {

    static let archiveContentType: UTType =
        UTType(filenameExtension: "xrlsession") ?? .data

    var exportsDirectory: URL {
        root.appending(path: "Exports", directoryHint: .isDirectory)
    }

    func exportSession(_ session: SavedSession) throws -> URL {
        try withStagingDirectory { staging in
            try copyForExport(folder(for: session.id), to: staging)
            return try writeArchive(from: staging, name: sanitize(session.name))
        }
    }

    func exportUnreadable(_ session: UnreadableSession) throws -> URL {
        try writeArchive(from: session.folder.url, name: sanitize(session.name))
    }

    @concurrent
    func exportAllSessions() async throws -> URL {
        try Task.checkCancellation()
        let result = try makeExportArchive()
        try Task.checkCancellation()
        return result
    }

    private func makeExportArchive() throws -> URL {
        let fm = FileManager.default
        try fm.createDirectory(at: sessionsDirectory, withIntermediateDirectories: true)

        let archiveName = "ExploreRL-Sessions"
        let archiveURL =
            exportsDirectory
            .appendingPathComponent(archiveName)
            .appendingPathExtension("xrlsession")

        if fm.fileExists(atPath: archiveURL.path),
            let archiveMod = modificationDate(of: archiveURL),
            let latestSource = latestModificationDate(under: sessionsDirectory),
            archiveMod >= latestSource
        {
            return archiveURL
        }

        return try withStagingDirectory { staging in
            for folder in savedFolders() {
                try Task.checkCancellation()
                let copy = staging.appending(
                    path: folder.url.lastPathComponent, directoryHint: .isDirectory)
                do {
                    guard try librarySession(in: folder).origin != .autosaved else { continue }
                } catch {
                    try fm.copyItem(at: folder.url, to: copy)
                    continue
                }
                try fm.createDirectory(at: copy, withIntermediateDirectories: true)
                try copyForExport(folder, to: copy)
            }
            return try writeArchive(from: staging, name: archiveName)
        }
    }

    private func copyForExport(_ folder: SessionFolder, to destination: URL) throws {
        let copy = SessionFolder(url: destination)
        let document = try SessionDocument(
            session: librarySession(in: folder),
            history: (try? history(in: folder)) ?? TrainingHistory())
        try write(document, to: copy)
        if folder.checkpoint.fileExists {
            try FileManager.default.copyItem(at: folder.checkpoint, to: copy.checkpoint)
        }
        try LearningVersions(savedIn: folder).copy(
            to: copy.versions, before: document.session.results.currentTimestep)
    }

    func invalidateExportCache() {
        try? FileManager.default.removeItem(
            at:
                exportsDirectory
                .appendingPathComponent("ExploreRL-Sessions")
                .appendingPathExtension("xrlsession")
        )
    }

    func importSessions(from url: URL) throws -> Int {
        try withStagingDirectory { staging in
            try extractArchive(at: url, to: staging)
            let folders = agentFolders(under: staging)
            guard !folders.isEmpty else { throw CocoaError(.fileReadCorruptFile) }

            var failures: [any Error] = []
            for folder in folders {
                do {
                    try importSession(from: folder)
                } catch {
                    failures.append(error)
                }
            }
            guard let failure = failures.first else { return folders.count }
            guard failures.count < folders.count else { throw failure }
            throw SessionImportError(
                imported: folders.count - failures.count, failed: failures.count)
        }
    }

    private func importSession(from folder: SessionFolder) throws {
        var session: SavedSession
        let history: TrainingHistory
        do {
            session = try self.session(in: folder)
            history = try self.history(in: folder)
        } catch {
            throw SessionReadError(reading: error)
        }
        if session.origin == .autosaved { session.origin = .saved }
        if self.folder(for: session.id).url.fileExists {
            session.id = UUID()
        }
        try replaceFolder(for: session.id) { staged in
            if folder.checkpoint.fileExists {
                try FileManager.default.moveItem(at: folder.checkpoint, to: staged.checkpoint)
            }
            add(LearningVersions(savedIn: folder), of: session, to: staged)
            try write(history, to: staged)
            try write(session, to: staged)
        }
    }

    private func agentFolders(under directory: URL) -> [SessionFolder] {
        let folder = SessionFolder(url: directory)
        if folder.hasSummary || folder.hasDocument { return [folder] }
        let contents = try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil)
        return (contents ?? []).filter(\.hasDirectoryPath).flatMap(agentFolders)
    }
}

nonisolated extension SessionStorage {

    fileprivate func writeArchive(from source: URL, name: String) throws -> URL {
        let fm = FileManager.default
        try fm.createDirectory(at: exportsDirectory, withIntermediateDirectories: true)

        let destination =
            exportsDirectory
            .appendingPathComponent(name)
            .appendingPathExtension("xrlsession")

        return try withStagingDirectory { staging in
            let archive = staging.appending(path: "archive.xrlsession")
            try writeArchive(from: source, to: archive)
            if destination.fileExists { try fm.removeItem(at: destination) }
            try fm.moveItem(at: archive, to: destination)
            return destination
        }
    }

    func writeArchive(from source: URL, to destination: URL) throws {

        guard
            let writeStream = ArchiveByteStream.fileStream(
                path: FilePath(destination.path),
                mode: .writeOnly,
                options: [.create, .truncate],
                permissions: FilePermissions(rawValue: 0o644)
            )
        else { throw CocoaError(.fileWriteUnknown) }
        defer { try? writeStream.close() }

        guard
            let compressStream = ArchiveByteStream.compressionStream(
                using: .lzfse,
                writingTo: writeStream
            )
        else { throw CocoaError(.fileWriteUnknown) }
        defer { try? compressStream.close() }

        guard
            let encodeStream = ArchiveStream.encodeStream(
                writingTo: compressStream
            )
        else { throw CocoaError(.fileWriteUnknown) }
        defer { try? encodeStream.close() }

        guard let keySet = ArchiveHeader.FieldKeySet("TYP,PAT,DAT,MOD") else {
            throw CocoaError(.fileWriteUnknown)
        }

        try encodeStream.writeDirectoryContents(
            archiveFrom: FilePath(source.path),
            keySet: keySet
        )
    }

    func extractArchive(at source: URL, to destination: URL) throws {
        guard
            let readStream = ArchiveByteStream.fileStream(
                path: FilePath(source.path),
                mode: .readOnly,
                options: [],
                permissions: FilePermissions(rawValue: 0o644)
            )
        else { throw CocoaError(.fileReadUnknown) }
        defer { try? readStream.close() }

        guard
            let decompressStream = ArchiveByteStream.decompressionStream(
                readingFrom: readStream
            )
        else { throw CocoaError(.fileReadCorruptFile) }
        defer { try? decompressStream.close() }

        guard
            let decodeStream = ArchiveStream.decodeStream(
                readingFrom: decompressStream
            )
        else { throw CocoaError(.fileReadCorruptFile) }
        defer { try? decodeStream.close() }

        guard
            let extractStream = ArchiveStream.extractStream(
                extractingTo: FilePath(destination.path),
                flags: [.ignoreOperationNotPermitted]
            )
        else { throw CocoaError(.fileReadUnknown) }
        defer { try? extractStream.close() }

        _ = try ArchiveStream.process(readingFrom: decodeStream, writingTo: extractStream)
    }

    fileprivate func sanitize(_ name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\:?%*|\"<>")
            .union(.newlines).union(.controlCharacters)
        return name.components(separatedBy: invalid)
            .joined(separator: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    fileprivate func modificationDate(of url: URL) -> Date? {
        try? FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date
    }

    fileprivate func latestModificationDate(under directory: URL) -> Date? {
        guard
            let enumerator = FileManager.default.enumerator(
                at: directory,
                includingPropertiesForKeys: [.contentModificationDateKey]
            )
        else { return nil }

        var latest: Date?
        for case let url as URL in enumerator {
            guard
                let date = try? url.resourceValues(forKeys: [.contentModificationDateKey])
                    .contentModificationDate
            else {
                continue
            }
            if latest == nil || date > latest! {
                latest = date
            }
        }
        return latest
    }
}
