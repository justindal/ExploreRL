import Foundation
import Testing

@testable import ExploreRL

struct AgentMergeTests {
    private let base = version("Snake", "1")

    @Test func testMerge_whenOnlyOneSideTrained_usesThatTraining() {
        #expect(merge(local: "2", remote: "1").training == .keepLocal)
        #expect(merge(local: "1", remote: "2").training == .takeRemote)
        #expect(merge(local: "1", remote: "1").training == .keepLocal)
    }

    @Test func testMerge_whenBothTrained_keepsBoth() {
        #expect(merge(local: "2", remote: "3").training == .keepBoth)
        #expect(merge(local: "2", remote: "2").training == .keepLocal)
    }

    @Test func testMerge_withoutCommonVersion_keepsBothUnlessTheyMatch() {
        let local = Self.version("Snake", "1")
        #expect(
            AgentMerge(base: nil, local: local, remote: Self.version("Snake", "2")).training
                == .keepBoth)
        #expect(
            AgentMerge(base: nil, local: local, remote: Self.version("Snake", "1")).training
                == .keepLocal)
    }

    @Test func testMerge_whenBothRenamed_usesTheLatestName() {
        let early = Self.version("Early", "1", renamedAt: 10)
        let late = Self.version("Late", "1", renamedAt: 20)
        #expect(AgentMerge(base: base, local: early, remote: late).name == "Late")
        #expect(AgentMerge(base: base, local: late, remote: early).name == "Late")
    }

    @Test func testMerge_whenOneRenamedAndTheOtherTrained_appliesBoth() {
        let renamed = Self.version("Renamed", "1", renamedAt: 10)
        let trained = Self.version("Snake", "2")
        let here = AgentMerge(base: base, local: renamed, remote: trained)
        #expect(here.training == .takeRemote && here.name == "Renamed")
        let there = AgentMerge(base: base, local: trained, remote: renamed)
        #expect(there.training == .keepLocal && there.name == "Renamed")
    }

    private func merge(local: String, remote: String) -> AgentMerge {
        AgentMerge(
            base: base, local: Self.version("Snake", local), remote: Self.version("Snake", remote))
    }

    private static func version(
        _ name: String, _ revision: String, renamedAt: TimeInterval? = nil
    ) -> AgentVersion {
        AgentVersion(
            name: name, renamedAt: renamedAt.map(Date.init(timeIntervalSince1970:)),
            revision: revision)
    }
}
