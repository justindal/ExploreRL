import Foundation
import Testing

@testable import ExploreRL

struct LearningVersionTests {
    private let fixture = SessionStorageFixture()

    @Test func testMilestones_coverTheStartAndTheFirstHalf() {
        #expect(LearningMilestones(totalTimesteps: 100_000).steps == [0, 10_000, 25_000, 50_000])
        #expect(LearningMilestones(totalTimesteps: 3).steps == [0, 1])
        #expect(LearningMilestones(totalTimesteps: 0).steps == [0])
    }

    @Test func testMilestones_ofALargeAgent_fitInOneFile() {
        let carRacing = LearningMilestones(totalTimesteps: 100_000, versionSize: 17_000_000)
        #expect(carRacing.steps == [0, 50_000])
        for size in stride(from: 1_000_000, through: 45_000_000, by: 1_000_000) {
            let milestones = LearningMilestones(totalTimesteps: 100_000, versionSize: size)
            #expect(milestones.steps.count * size <= LearningMilestones.spaceLimit)
            #expect(milestones.steps.first == 0)
        }
    }

    @Test func testNextCapture_waitsForTheNextMilestone() throws {
        let versions = try fixture.versions(at: [])
        #expect(versions.nextCapture(from: 0, totalTimesteps: 1_000) == 0)
        let started = try fixture.versions(at: [0], totalTimesteps: 1_000)
        #expect(started.nextCapture(from: 0, totalTimesteps: 1_000) == 100)
        #expect(started.nextCapture(from: 60, totalTimesteps: 1_000) == 100)
        #expect(started.nextCapture(from: 120, totalTimesteps: 1_000) == 120)
        let done = try fixture.versions(at: [0, 100, 250, 500], totalTimesteps: 1_000)
        #expect(done.nextCapture(from: 1_000, totalTimesteps: 1_000) == nil)
        #expect(done.nextCapture(from: 1_000, totalTimesteps: 1_100) == nil)
        #expect(done.nextCapture(from: 1_000, totalTimesteps: 2_000) == 1_000)
    }

    @Test func testCapture_afterMoreTrainingWasAdded_spreadsTheVersions() throws {
        let versions = try fixture.versions(at: [0, 100, 250, 500], totalTimesteps: 1_000)
        try versions.capture(at: 1_000, totalTimesteps: 2_000) {
            try fixture.addCheckpoint(to: $0, weights: "later")
        }
        #expect(versions.steps == [0, 250, 500, 1_000])
    }

    @Test func testCapture_thatFails_leavesNothingBehind() throws {
        let versions = try fixture.versions(at: [0], totalTimesteps: 1_000)
        #expect(throws: CocoaError.self) {
            try versions.capture(at: 100, totalTimesteps: 1_000) { _ in
                throw CocoaError(.fileWriteOutOfSpace)
            }
        }
        #expect(versions.steps == [0])
    }

    @Test func testSave_keepsOnlyEarlierVersionsWithoutTheOptimizer() throws {
        let folder = try fixture.addAgent(versions: [0, 600, 3_000, 6_000])
        let saved = LearningVersion.list(in: folder.versions)
        #expect(saved.map(\.step) == [0, 600, 3_000])
        for version in saved {
            let files = try fixture.contents(of: version.checkpoint)
            #expect(files == ["policy.safetensors": Data("step \(version.step)".utf8)])
        }
    }

    @Test func testSave_withoutVersions_addsNoFolder() throws {
        #expect(try !fixture.addAgent().versions.fileExists)
    }

    @Test func testTemporaryVersions_areRemovedWhenTheRunIsGone() throws {
        var versions: LearningVersions? = try fixture.versions(at: [0])
        let staging = fixture.root.appending(path: ".Staging")
        #expect(try !fixture.contents(of: staging).isEmpty)
        versions = nil
        #expect(try fixture.contents(of: staging).isEmpty)
        #expect(versions == nil)
    }

    @Test func testUpdate_fromARecentRun_movesItsVersions() async throws {
        let agent = SessionStorageFixture.session(name: "Agent")
        try fixture.addAgent(agent)
        var run = SessionStorageFixture.session(name: "Run")
        run.parentID = agent.id
        let checkpoint = fixture.root.appending(path: "run")
        try fixture.addCheckpoint(to: checkpoint)
        try await fixture.storage.saveRun(
            run, history: SessionStorageFixture.state.history, checkpoint: checkpoint,
            versions: fixture.versions(at: [0, 600]), protecting: [])
        _ = try fixture.storage.updateAgent(agent.id, from: run)
        let folder = fixture.storage.folder(for: agent.id)
        #expect(LearningVersion.list(in: folder.versions).map(\.step) == [0, 600])
    }
}
