//
//  SavedSession.swift
//  ExploreRL
//

import Foundation

nonisolated enum SessionOrigin: String, Codable, Sendable {
    case saved
    case autosaved
    case downloaded
}

nonisolated struct SavedSession: Identifiable, Equatable, Codable, Sendable {
    static let currentFormatVersion = 1

    let formatVersion: Int
    var id: UUID
    var name: String
    var environmentID: String
    var algorithmType: AlgorithmType
    var trainingConfig: TrainingConfig
    var results: TrainingResults
    var envSettings: [String: SettingValue]
    var savedAt: Date
    var modifiedAt: Date
    var environmentVersion: Int?
    var observationVersion: Int?
    var activeTrainingSeconds: TimeInterval?
    var timingStartTimestep: Int?
    var learningResumesAt: Int?
    var appVersion: String?
    var gymnazoVersion: String?
    var parentID: UUID?
    var parentRevision: String?
    var revision: String?
    var renamedAt: Date?
    var updatedFromRun: UUID?
    var origin: SessionOrigin

    init(
        id: UUID,
        name: String,
        environmentID: String,
        algorithmType: AlgorithmType,
        trainingConfig: TrainingConfig,
        results: TrainingResults,
        envSettings: [String: SettingValue],
        savedAt: Date,
        modifiedAt: Date? = nil,
        environmentVersion: Int? = nil,
        observationVersion: Int? = nil,
        activeTrainingSeconds: TimeInterval? = nil,
        timingStartTimestep: Int? = nil,
        learningResumesAt: Int? = nil,
        appVersion: String? = nil,
        gymnazoVersion: String? = nil,
        parentID: UUID? = nil,
        parentRevision: String? = nil,
        origin: SessionOrigin = .saved
    ) {
        formatVersion = Self.currentFormatVersion
        self.id = id
        self.name = name
        self.environmentID = environmentID
        self.algorithmType = algorithmType
        self.trainingConfig = trainingConfig
        self.results = results
        self.envSettings = envSettings
        self.savedAt = savedAt
        self.modifiedAt = modifiedAt ?? savedAt
        self.environmentVersion = environmentVersion
        self.observationVersion = observationVersion
        self.activeTrainingSeconds = activeTrainingSeconds
        self.timingStartTimestep = timingStartTimestep
        self.learningResumesAt = learningResumesAt
        self.appVersion = appVersion
        self.gymnazoVersion = gymnazoVersion
        self.parentID = parentID
        self.parentRevision = parentRevision
        self.origin = origin
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(from: decoder, results: c.decode(TrainingResults.self, forKey: .results))
    }

    init(from decoder: any Decoder, results: @autoclosure () throws -> TrainingResults) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let savedFormat = try c.decodeIfPresent(Int.self, forKey: .formatVersion) ?? 0
        guard savedFormat <= Self.currentFormatVersion else { throw SessionReadError.newerVersion }
        formatVersion = Self.currentFormatVersion
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        environmentID = try c.decode(String.self, forKey: .environmentID)
        algorithmType = try c.decode(AlgorithmType.self, forKey: .algorithmType)
        trainingConfig = try c.decode(TrainingConfig.self, forKey: .trainingConfig)
        self.results = try results()
        envSettings = try c.decode([String: SettingValue].self, forKey: .envSettings)
        savedAt = try c.decode(Date.self, forKey: .savedAt)
        modifiedAt = try c.decodeIfPresent(Date.self, forKey: .modifiedAt) ?? savedAt
        environmentVersion = try c.decodeIfPresent(Int.self, forKey: .environmentVersion)
        observationVersion = try c.decodeIfPresent(Int.self, forKey: .observationVersion)
        activeTrainingSeconds = try c.decodeIfPresent(
            TimeInterval.self, forKey: .activeTrainingSeconds)
        timingStartTimestep = try c.decodeIfPresent(Int.self, forKey: .timingStartTimestep)
        learningResumesAt = try c.decodeIfPresent(Int.self, forKey: .learningResumesAt)
        appVersion = try c.decodeIfPresent(String.self, forKey: .appVersion)
        gymnazoVersion = try c.decodeIfPresent(String.self, forKey: .gymnazoVersion)
        parentID = try c.decodeIfPresent(UUID.self, forKey: .parentID)
        parentRevision = try c.decodeIfPresent(String.self, forKey: .parentRevision)
        revision = try c.decodeIfPresent(String.self, forKey: .revision)
        renamedAt = try c.decodeIfPresent(Date.self, forKey: .renamedAt)
        updatedFromRun = try c.decodeIfPresent(UUID.self, forKey: .updatedFromRun)
        origin = try c.decodeIfPresent(SessionOrigin.self, forKey: .origin) ?? .saved
    }
}

nonisolated extension SavedSession {
    /// Identifies what the agent has learned. It changes with new training, not with a new name.
    ///
    /// Agents saved before revisions existed get one from their results, so that copies of the same
    /// file match on every device.
    var trainingRevision: String {
        revision
            ?? "\(results.currentTimestep)-\(results.episodeCount)-\(Int(savedAt.timeIntervalSince1970))"
    }

    static func newRevision() -> String { UUID().uuidString }
}
