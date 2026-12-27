import Foundation
import Gymnazo
import Observation

@Observable
final class PresetsViewModel {
    private(set) var presets: [EnvironmentPreset]
    var presetToShow: UUID?
    private let storage: PresetStorage

    init(storage: PresetStorage = .shared) {
        self.storage = storage
        presets = storage.presets()
    }

    func preset(withID id: UUID) -> EnvironmentPreset? {
        presets.first { $0.id == id }
    }

    func presets(for environmentID: String) -> [EnvironmentPreset] {
        presets.filter { $0.environmentID == environmentID }
    }

    /// The presets to choose from for an environment, starting with the built-in ones.
    func choices(for environmentID: String) -> [EnvironmentPreset] {
        EnvironmentPreset.builtIn(for: environmentID) + presets(for: environmentID)
    }

    func match(for settings: ComparedSettings) -> EnvironmentPreset? {
        choices(for: settings.environmentID).first { $0.matches(settings) }
    }

    func suggestedName(_ name: String, for environmentID: String) -> String {
        SessionName.suggested(
            for: name, existing: choices(for: environmentID).map(\.name))
    }

    func save(_ preset: EnvironmentPreset) throws {
        var preset = preset
        preset.modifiedAt = .now
        try storage.save(preset)
        presets = storage.presets()
    }

    func rename(_ preset: EnvironmentPreset, to name: String) throws {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name != preset.name else { return }
        var renamed = preset
        renamed.name = name
        try save(renamed)
    }

    func delete(_ preset: EnvironmentPreset) throws {
        try storage.delete(preset.id)
        presets = storage.presets()
    }

    @discardableResult
    func importPreset(from url: URL) async throws -> EnvironmentPreset {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer { if didAccess { url.stopAccessingSecurityScopedResource() } }
        var preset = try storage.preset(at: url)
        let environments = await Array(Gymnazo.registry().values).withoutVersionAliases
        guard environments.contains(where: { $0.id == preset.environmentID }) else {
            throw PresetError.unknownEnvironment
        }
        preset = preset.limited()
        if preset.isBuiltIn || self.preset(withID: preset.id) != nil { preset.id = UUID() }
        let name = preset.name.trimmingCharacters(in: .whitespacesAndNewlines)
        preset.name = suggestedName(name.isEmpty ? "Preset" : name, for: preset.environmentID)
        try save(preset)
        return preset
    }
}
