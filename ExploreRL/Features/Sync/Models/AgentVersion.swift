import Foundation

/// The parts of an agent that sync compares: its name and what it has learned.
nonisolated struct AgentVersion: Codable, Equatable, Sendable {
    var name: String
    var renamedAt: Date?
    var revision: String

    /// Whether both have the same name and training. The time of a rename only settles conflicts.
    func matches(_ other: AgentVersion?) -> Bool {
        name == other?.name && revision == other?.revision
    }
}

nonisolated extension SavedSession {
    var version: AgentVersion {
        AgentVersion(name: name, renamedAt: renamedAt, revision: trainingRevision)
    }
}
