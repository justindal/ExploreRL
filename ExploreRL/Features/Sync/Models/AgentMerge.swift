import Foundation

/// How an agent on this device and its copy in iCloud become one again.
nonisolated struct AgentMerge: Equatable, Sendable {
    enum Training: Sendable {
        case keepLocal
        case takeRemote
        /// Both have training the other lacks, so the local agent moves to an entry of its own.
        case keepBoth
    }

    let training: Training
    let name: String
    let renamedAt: Date?

    /// - Parameter base: The version that both sides last had in common.
    init(base: AgentVersion?, local: AgentVersion, remote: AgentVersion) {
        training =
            if local.revision == remote.revision || remote.revision == base?.revision {
                .keepLocal
            } else if local.revision == base?.revision {
                .takeRemote
            } else {
                .keepBoth
            }
        let usesLocalName = training != .keepBoth && Self.prefersLocalName(base, local, remote)
        name = usesLocalName ? local.name : remote.name
        renamedAt = usesLocalName ? local.renamedAt : remote.renamedAt
    }

    private static func prefersLocalName(
        _ base: AgentVersion?, _ local: AgentVersion, _ remote: AgentVersion
    ) -> Bool {
        guard local.name != base?.name else { return false }
        guard remote.name != base?.name else { return true }
        return (local.renamedAt ?? .distantPast) > (remote.renamedAt ?? .distantPast)
    }
}
