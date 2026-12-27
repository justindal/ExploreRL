import Foundation

/// Keeps each preset in a file of its own, in the same form as an exported one.
nonisolated struct PresetStorage: Sendable {
    static let shared = PresetStorage(
        directory: SessionStorage.shared.root.appending(
            path: "Presets", directoryHint: .isDirectory))

    let directory: URL

    /// The presets that can be read, by name.
    func presets() -> [EnvironmentPreset] {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil)) ?? []
        return files
            .filter { $0.pathExtension == EnvironmentPreset.fileExtension }
            .compactMap { try? preset(at: $0) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func preset(at url: URL) throws -> EnvironmentPreset {
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            return try decoder.decode(EnvironmentPreset.self, from: data)
        } catch let error as PresetError {
            throw error
        } catch {
            throw PresetError.damaged
        }
    }

    func save(_ preset: EnvironmentPreset) throws {
        try write(preset, to: file(for: preset.id))
    }

    func delete(_ id: UUID) throws {
        let file = file(for: id)
        guard file.fileExists else { return }
        try FileManager.default.removeItem(at: file)
    }

    func export(_ preset: EnvironmentPreset) throws -> URL {
        let name = SessionName.fileName(for: preset.name)
        let url = FileManager.default.temporaryDirectory
            .appending(path: "Presets", directoryHint: .isDirectory)
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
            .appending(path: name.isEmpty ? "Preset" : name)
            .appendingPathExtension(EnvironmentPreset.fileExtension)
        try write(preset, to: url)
        return url
    }

    private func file(for id: UUID) -> URL {
        directory.appending(path: id.uuidString)
            .appendingPathExtension(EnvironmentPreset.fileExtension)
    }

    private func write(_ preset: EnvironmentPreset, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try encoder.encode(preset).write(to: url, options: .atomic)
    }
}
