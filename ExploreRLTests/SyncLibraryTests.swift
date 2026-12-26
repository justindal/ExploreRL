import CloudKit
import Foundation
import Testing

@testable import ExploreRL

struct SyncLibraryTests {
    private let cloud: SimulatedCloud
    private let phone: SimulatedDevice
    private let mac: SimulatedDevice

    init() throws {
        cloud = SimulatedCloud()
        phone = try SimulatedDevice("iPhone", cloud)
        mac = try SimulatedDevice("Mac", cloud)
    }

    private func settle() throws {
        for _ in 0..<3 {
            try phone.sync()
            try mac.sync()
        }
        #expect(phone.library.work() == SyncLibrary.Work())
        #expect(mac.library.work() == SyncLibrary.Work())
    }

    private func addSharedAgent(_ name: String = "Snake") throws -> UUID {
        let id = try phone.addAgent(name)
        try settle()
        return id
    }

    // MARK: - Basics

    @Test func testNewAgent_arrivesCompleteButWithoutReplayData() throws {
        let id = try addSharedAgent()
        let sent = phone.storage.folder(for: id)
        let received = mac.storage.folder(for: id)

        #expect(mac.storage.agent(withID: id) == phone.storage.agent(withID: id))
        #expect(try mac.storage.history(in: received) == phone.storage.history(in: sent))
        #expect(try mac.weights(of: id) == "weights")
        #expect(sent.replayData.fileExists && !received.replayData.fileExists)
    }

    @Test func testLearningVersions_syncWithTheAgent() throws {
        let session = SessionStorageFixture.session()
        try phone.fixture.addAgent(session, versions: [0, 600, 1_500])
        try settle()
        let sent = phone.storage.folder(for: session.id).versions
        let received = mac.storage.folder(for: session.id).versions
        #expect(LearningVersion.list(in: received).map(\.step) == [0, 600, 1_500])
        #expect(try phone.fixture.contents(of: sent) == mac.fixture.contents(of: received))

        try mac.train(session.id, weights: "better")
        try settle()
        #expect(!sent.fileExists)
        #expect(cloud.record(for: session.id)?[AgentRecord.Field.versions] == nil)
    }

    @Test func testRecentRuns_stayOnTheDevice() async throws {
        let checkpoint = phone.fixture.root.appending(path: "run")
        try phone.fixture.addCheckpoint(to: checkpoint)
        let run = SessionStorageFixture.session()
        try await phone.storage.saveRun(
            run, history: SessionStorageFixture.state.history, checkpoint: checkpoint, protecting: [])
        try settle()
        #expect(cloud.agentIDs.isEmpty)

        _ = try phone.storage.keepRun(run.id, as: "Kept")
        try settle()
        #expect(mac.names == ["Kept"])
    }

    @Test func testRename_sendsOnlyTheName() throws {
        let id = try addSharedAgent()
        _ = try phone.storage.rename(id, to: "Renamed")
        try settle()

        #expect(mac.names == ["Renamed"])
        let fields = try #require(cloud.receivedFields.last)
        #expect(!fields.contains(AgentRecord.Field.checkpoint))
        #expect(!fields.contains(AgentRecord.Field.history))
        #expect(phone.storage.folder(for: id).replayData.fileExists)
    }

    @Test func testUpdate_replacesTheAgentOnTheOtherDevice() throws {
        let id = try addSharedAgent()
        try phone.train(id, weights: "better")
        try settle()

        #expect(mac.names == ["Snake"])
        #expect(try mac.weights(of: id) == "better")
        #expect(mac.storage.agent(withID: id)?.results.currentTimestep == 9_000)
    }

    @Test func testDelete_removesTheAgentEverywhere() throws {
        let id = try addSharedAgent()
        try mac.storage.delete(sessionID: id)
        try settle()
        #expect(phone.names.isEmpty && mac.names.isEmpty && cloud.agentIDs.isEmpty)
    }

    @Test func testDeleteAll_removesEveryAgentEverywhere() throws {
        _ = try addSharedAgent("First")
        _ = try addSharedAgent("Second")
        try phone.storage.deleteAll()
        try settle()
        #expect(mac.names.isEmpty && cloud.agentIDs.isEmpty)
    }

    @Test func testMissingFolder_withoutADeletion_downloadsAgain() throws {
        let id = try addSharedAgent()
        try FileManager.default.removeItem(at: mac.storage.folder(for: id).url)
        try settle()
        #expect(mac.names == ["Snake"] && phone.names == ["Snake"])
    }

    @Test func testRelaunch_sendsNothingTwice() throws {
        _ = try addSharedAgent()
        let saves = cloud.receivedFields.count
        try phone.relaunch()
        try mac.relaunch()
        try settle()
        #expect(cloud.receivedFields.count == saves)
    }

    // MARK: - Changes on two devices

    @Test func testRenamedOnBoth_latestNameWins() throws {
        let id = try addSharedAgent()
        _ = try phone.storage.rename(id, to: "First")
        _ = try mac.storage.update(id) {
            $0.name = "Second"
            $0.renamedAt = .now.addingTimeInterval(60)
        }
        try settle()
        #expect(phone.names == ["Second"] && mac.names == ["Second"])
    }

    @Test func testRenamedOnOneAndTrainedOnTheOther_appliesBoth() throws {
        let id = try addSharedAgent()
        _ = try phone.storage.rename(id, to: "Renamed")
        try mac.train(id, weights: "better")
        try settle()
        for device in [phone, mac] {
            #expect(device.names == ["Renamed"])
            #expect(try device.weights(of: id) == "better")
        }
    }

    @Test func testTrainedOnBoth_keepsBoth() throws {
        let id = try addSharedAgent()
        try phone.train(id, weights: "phone")
        try mac.train(id, weights: "mac")
        try settle()
        for device in [phone, mac] {
            #expect(device.names == ["Snake", "Snake (Mac)"])
            #expect(try device.weights(named: "Snake") == "phone")
            #expect(try device.weights(named: "Snake (Mac)") == "mac")
        }
    }

    @Test func testDeletedOnOneAndRenamedOnTheOther_isDeleted() throws {
        let id = try addSharedAgent()
        try phone.storage.delete(sessionID: id)
        _ = try mac.storage.rename(id, to: "Renamed")
        try settle()
        #expect(phone.names.isEmpty && mac.names.isEmpty)
    }

    @Test(arguments: [true, false])
    func testDeletedOnOneAndTrainedOnTheOther_keepsTheTraining(deletionSyncsFirst: Bool) throws {
        let id = try addSharedAgent()
        try phone.storage.delete(sessionID: id)
        try mac.train(id, weights: "better")
        try (deletionSyncsFirst ? phone : mac).send()
        try settle()
        for device in [phone, mac] {
            #expect(device.names == ["Snake"])
            #expect(try device.weights(named: "Snake") == "better")
        }
    }

    @Test func testTrainingAfterADownload_canNotReplaceTrainingItNeverHad() throws {
        let id = try addSharedAgent()
        let start = try #require(mac.storage.agent(withID: id)).trainingRevision
        try phone.train(id, weights: "phone")
        try settle()

        var run = SessionStorageFixture.session()
        run.parentID = id
        run.parentRevision = start
        let checkpoint = mac.storage.folder(for: id).checkpoint
        #expect(throws: RecentRunError.agentChanged) {
            try mac.storage.updateAgent(
                id, with: run, history: TrainingHistory(), checkpoint: checkpoint)
        }
        #expect(try mac.weights(of: id) == "phone")
    }

    @Test func testUpdatingTwiceFromTheSameRun_isAllowed() throws {
        let id = try phone.addAgent("Snake")
        var run = SessionStorageFixture.session()
        run.parentID = id
        run.parentRevision = phone.storage.agent(withID: id)?.trainingRevision
        for _ in 1...2 {
            let checkpoint = phone.fixture.root.appending(path: UUID().uuidString)
            try phone.fixture.addCheckpoint(to: checkpoint)
            _ = try phone.storage.updateAgent(
                id, with: run, history: TrainingHistory(), checkpoint: checkpoint)
        }
    }

    // MARK: - Turning sync on

    @Test func testSameImportedFileOnBothDevices_staysOneAgent() throws {
        let session = SessionStorageFixture.session(name: "Imported")
        try phone.fixture.addAgent(session)
        try mac.fixture.addAgent(session)
        try settle()
        #expect(phone.names == ["Imported"] && mac.names == ["Imported"])
        #expect(cloud.agentIDs == [session.id])
    }

    @Test func testAgentsFromBeforeTheNewStorage_upload() throws {
        let folder = try phone.fixture.addOldAgent()
        try settle()
        #expect(mac.storage.listSessions().map(\.id.uuidString) == [folder.url.lastPathComponent])
    }

    @Test func testForgettingAndTurningOnAgain_changesNothing() throws {
        _ = try addSharedAgent()
        try SyncLibrary.forget(in: mac.storage)
        #expect(mac.names == ["Snake"])
        let again = try SyncLibrary(storage: mac.storage, deviceName: "Mac")
        for id in cloud.agentIDs { try again.receive(cloud.record(for: id)!) }
        #expect(again.work() == SyncLibrary.Work() && mac.names == ["Snake"])
    }

    @Test func testDeletingWhileSyncIsOff_keepsTheCopyInICloud() throws {
        let id = try addSharedAgent()
        try SyncLibrary.forget(in: mac.storage)
        try mac.storage.delete(sessionID: id)
        let again = try SyncLibrary(storage: mac.storage, deviceName: "Mac")
        #expect(again.work() == SyncLibrary.Work())
        try again.receive(cloud.record(for: id)!)
        #expect(mac.names == ["Snake"])
    }

    // MARK: - Newer versions of the app

    @Test func testDetailsFromANewerApp_showAsUnreadableAndStayUnchanged() throws {
        let id = try addSharedAgent()
        cloud.change(id) { record in
            let data = record.encryptedValues[AgentRecord.Field.summary] as! Data
            var details = try! JSONSerialization.jsonObject(with: data) as! [String: Any]
            details["formatVersion"] = SavedSession.currentFormatVersion + 1
            details["revision"] = "newer"
            record.encryptedValues[AgentRecord.Field.summary] =
                try! JSONSerialization.data(withJSONObject: details)
            record[AgentRecord.Field.revision] = "newer"
        }
        let saves = cloud.receivedFields.count
        try settle()

        #expect(mac.storage.listing().unreadable.map(\.reason) == [.newerVersion])
        #expect(mac.storage.listing().unreadable.map(\.name) == ["Snake"])
        #expect(cloud.receivedFields.count == saves)
    }

    @Test func testRecordFromANewerApp_showsItsName() throws {
        let id = try addSharedAgent()
        cloud.change(id) { record in
            record[AgentRecord.Field.format] = AgentRecord.format + 1
            record[AgentRecord.Field.revision] = "newer"
            record.encryptedValues[AgentRecord.Field.name] = "From the future"
        }
        try settle()
        #expect(mac.storage.listing().unreadable.map(\.reason) == [.newerVersion])
        #expect(mac.storage.listing().unreadable.map(\.name) == ["From the future"])
    }

    // MARK: - Trouble

    @Test func testRecordWithoutItsFiles_isDownloadedLater() throws {
        let id = try phone.addAgent("Snake")
        try phone.send()
        let record = CKRecord(
            recordType: AgentRecord.type, recordID: AgentRecord.recordID(for: id))
        record.set(try #require(phone.storage.agent(withID: id)).version)

        #expect(throws: SyncStorageError.self) { try mac.library.receive(record) }
        #expect(mac.library.work().downloads == [id] && mac.names.isEmpty)
        try mac.send()
        #expect(mac.names == ["Snake"])
    }

    @Test func testZoneThatWasReset_uploadsEverythingAgain() throws {
        let id = try addSharedAgent()
        try phone.library.startOver(accountID: "account")
        #expect(phone.library.work().uploads == [id])
        #expect(phone.library.ledger.accountID == "account")
    }

    @Test func testUploadFiles_areRemovedAfterSending() throws {
        let id = try phone.addAgent("Snake")
        let record = try #require(try phone.library.makeRecord(for: id))
        let file = try #require((record[AgentRecord.Field.checkpoint] as? CKAsset)?.fileURL)
        #expect(file.fileExists)
        try phone.library.didSave(record)
        #expect(!file.fileExists)
    }
}
