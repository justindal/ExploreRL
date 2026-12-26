import AVFoundation
import CoreGraphics
import Foundation
import Gymnazo
import Testing

@testable import ExploreRL

@Suite(.serialized) @MainActor
struct WatchTests {
    private let fixture = SessionStorageFixture()

    // MARK: Versions

    @Test func testVersions_endWithTheAgentItself() throws {
        var session = SessionStorageFixture.session()
        let folder = try fixture.addAgent(session, versions: [0, 600, 1_500, 3_000])
        let versions = session.watchVersions(in: fixture.storage)
        #expect(versions.map(\.step) == [0, 600, 1_500, 3_000, 6_000])
        #expect(
            versions.map(\.title) == ["Untrained", "10% trained", "25% trained", "50% trained", "Latest"])
        #expect(versions.last?.checkpoint == folder.checkpoint)
        session.trainingConfig.totalTimesteps = 6_000
        #expect(session.watchVersions(in: fixture.storage).last?.title == "Finished")
        #expect(session.canBeWatched(in: fixture.storage))
    }

    @Test func testAgentWithoutEarlierVersions_cantBeWatched() throws {
        let session = SessionStorageFixture.session()
        try fixture.addAgent(session)
        #expect(!session.canBeWatched(in: fixture.storage))
    }

    // MARK: Playing

    @Test func testPanels_moveTogetherAndWaitForTheSlowestAgent() async throws {
        let recorder = FakeRecorder(lengths: [0: 40, 1_500: 60, 6_000: 90])
        recorder.held = [1_500]
        let vm = viewModel(recorder)
        await vm.open(stepsPerSecond: 30)
        vm.pause()
        try await waitUntil { recorder.finished.count == 2 }
        vm.resume()
        for _ in 0..<5 { _ = vm.advance() }
        #expect(vm.phase == .preparing)

        recorder.held = []
        try await waitUntil { recorder.finished.count == 3 }
        #expect(vm.advance() && vm.phase == .playing)
        for step in 1...89 {
            #expect(vm.advance() == (step < 89))
            #expect(vm.lanes.map { $0.frame?.score } == [40, 60, 90].map { Double(min(step, $0 - 1)) })
            #expect(vm.lanes.map(\.isDone) == [step >= 39, step >= 59, step >= 89])
        }
        #expect(vm.phase == .finished)
        #expect(vm.lanes.map(\.message) == ["Over in 39 steps", "Over in 59 steps", "Reached the time limit"])
        vm.close()
    }

    @Test func testChoosingAVersion_keepsTheStartAndTheOtherRecordings() async throws {
        let recorder = FakeRecorder()
        let vm = viewModel(recorder)
        await vm.open(stepsPerSecond: 30)
        #expect(vm.shownVersions.map(\.step) == [0, 1_500, 6_000])
        #expect(vm.choices.map(\.step) == [600, 1_500, 3_000])
        try await waitUntil { vm.finishedRecording != nil }
        vm.choose(vm.versions[3])
        try await waitUntil { vm.finishedRecording != nil }
        #expect(vm.shownVersions.map(\.step) == [0, 3_000, 6_000])
        vm.choose(vm.versions[2])
        try await waitUntil { vm.finishedRecording != nil }
        #expect(recorder.started.map(\.step).sorted() == [0, 1_500, 3_000, 6_000])
        #expect(Set(recorder.started.map(\.seed)) == [vm.seed])

        vm.choose(vm.versions[0])
        #expect(vm.shownVersions.map(\.step) == [0, 1_500, 6_000])
        let seed = vm.seed
        vm.startOver()
        #expect(vm.seed != seed)
        vm.close()
    }

    @Test func testLeavingTheApp_stopsTheAgentsAndPicksUpWhereTheyWere() async throws {
        let recorder = FakeRecorder(lengths: [1_500: 50])
        recorder.held = [1_500]
        let vm = viewModel(recorder)
        await vm.open(stepsPerSecond: 30)
        try await waitUntil { recorder.finished.count == 2 }
        vm.setActive(false)
        try await waitUntil { recorder.cancelled == [1_500] }
        #expect(vm.finishedRecording == nil)

        recorder.held = []
        vm.setActive(true)
        try await waitUntil { vm.finishedRecording != nil }
        let clip = try #require(vm.finishedRecording?.lanes[1].clip)
        #expect(clip.count == 50)
        #expect((0..<50).allSatisfy { clip.frame(at: $0)?.score == Double($0) })
        vm.close()
    }

    @Test func testAVersionThatCantPlay_doesntStopTheOthers() async throws {
        let recorder = FakeRecorder(lengths: [0: 5, 6_000: 5])
        recorder.broken = [1_500]
        let vm = viewModel(recorder)
        await vm.open(stepsPerSecond: 30)
        vm.pause()
        try await waitUntil { recorder.finished.count == 2 && recorder.started.count == 3 }
        for _ in 0..<5 { await Task.yield() }
        vm.replay()
        vm.pause()
        vm.resume()
        while vm.advance() {}
        #expect(vm.phase == .finished)
        #expect(vm.lanes[1].failure != nil && vm.lanes[2].frame?.score == 4)
        #expect(vm.finishedRecording == nil)
        vm.close()
    }

    @Test func testClip_stopsAtItsLimit() {
        let clip = WatchClip(limit: 3)
        #expect(clip.add(WatchFrame(picture: 0, score: 0)))
        #expect(clip.add(WatchFrame(picture: 1, score: 1)))
        #expect(!clip.add(WatchFrame(picture: 2, score: 2)))
        #expect(clip.ending == .cut && clip.count == 3)
        #expect(!clip.add(WatchFrame(picture: 3, score: 3)))
        #expect(clip.count == 3)
    }

    // MARK: Agents

    @Test(arguments: [
        ("CartPole", AlgorithmType.dqn), ("FrozenLake", .qLearning), ("Pendulum", .sac),
        (MetroRunnerSettings.id, .ppo),
    ])
    func testRealAgents_playFromTheSameStart(
        environment: String, algorithm: AlgorithmType
    ) async throws {
        let session = try await trainedAgent(environment: environment, algorithm: algorithm)
        let vm = WatchViewModel(
            session: session, versions: session.watchVersions(in: fixture.storage))
        #expect(vm.versions.count == 5)
        await vm.open()
        #expect(vm.stepsPerSecond > 0)
        vm.pause()
        try await waitUntil { vm.finishedRecording != nil || vm.lanes.contains { $0.failure != nil } }
        let recording = try #require(vm.finishedRecording)
        let starts = recording.lanes.map { String(describing: $0.clip.frame(at: 0)!.picture) }
        #expect(Set(starts).count == 1)
        #expect(recording.lanes.allSatisfy { $0.clip.count > 1 })

        let url = try await exporter(recording).export { _ in }
        try await checkVideo(at: url)
        vm.close()
    }

    // MARK: Video

    @Test func testTiming_fitsEveryEnvironmentsSpeed() {
        for speed in [4.0, 10, 12, 15, 25, 30, 50, 60, 60.0 / 7] {
            for length in [2, 7, 100, 4_000] {
                let timing = WatchVideoTiming(length: length, stepsPerSecond: speed)
                let last = min(length, Int(speed * WatchVideoTiming.maximumSeconds)) - 1
                #expect(timing.indices.first == 0 && timing.indices.last == last)
                #expect((15...31).contains(timing.framesPerSecond))
                #expect(timing.seconds < 33)
                let played = Double(timing.indices.count * timing.repeats) / Double(timing.framesPerSecond)
                #expect(abs(played - Double(last + 1) / speed) < 1)
            }
        }
    }

    @Test func testVideo_whenCancelled_goesBackToTheStart() async throws {
        let video = WatchVideoViewModel()
        video.make(exporter(try await recordedCartPole(steps: 400)))
        #expect(video.isMaking)
        video.cancel()
        try await waitUntil { !video.isMaking }
        #expect(video.state == .idle)
    }

    private func recordedCartPole(steps: Int) async throws -> WatchRecording {
        let clip = WatchClip(limit: steps)
        for step in 0..<steps {
            clip.add(WatchFrame(picture: CartPoleSnapshot.zero, score: Double(step)))
        }
        let session = SessionStorageFixture.session()
        return WatchRecording(
            session: session, seed: 1, stepsPerSecond: 50,
            lanes: versions().prefix(3).map { WatchRecording.Lane(version: $0, clip: clip) })
    }

    private func exporter(_ recording: WatchRecording) -> WatchVideoExporter {
        WatchVideoExporter(
            recording: recording, title: "Test",
            palette: PlayPalette(environmentID: recording.session.environmentID, usesPosters: true),
            colorScheme: .light)
    }

    private func checkVideo(at url: URL) async throws {
        let asset = AVURLAsset(url: url)
        let track = try #require(try await asset.loadTracks(withMediaType: .video).first)
        #expect(try await track.load(.naturalSize) == CGSize(width: 1_080, height: 1_920))
        #expect(try await asset.load(.duration).seconds > 1.4)
        #if os(iOS)
            #expect(try await asset.load(.isCompatibleWithSavedPhotosAlbum))
        #endif
        let image = try await AVAssetImageGenerator(asset: asset).image(at: .zero).image
        #expect(image.width == 1_080)
    }

    // MARK: Helpers

    private func trainedAgent(
        environment: String, algorithm: AlgorithmType
    ) async throws -> SavedSession {
        let vm = TrainViewModel(storage: fixture.storage)
        vm.updateTrainingConfig(for: environment) {
            $0.algorithm = algorithm
            $0.totalTimesteps = 200
            $0.renderDuringTraining = false
            $0.dqn.netArch = [8]
            $0.sac.netArch = [8]
        }
        await vm.loadEnv(id: environment)
        vm.startTraining(for: environment)
        await vm.trainingTasks[environment]?.value
        try #require(vm.trainingState(for: environment).status == .completed)
        try await vm.saveSession(for: environment, name: "Watched")
        return try #require(fixture.storage.listing().sessions.first)
    }

    private func versions() -> [WatchVersion] {
        [0, 600, 1_500, 3_000, 6_000].map {
            WatchVersion(
                step: $0, checkpoint: fixture.root,
                stage: $0 == 0 ? .untrained : $0 == 6_000 ? .finished : .partial(Double($0) / 6_000))
        }
    }

    private func viewModel(_ recorder: FakeRecorder) -> WatchViewModel {
        WatchViewModel(
            session: SessionStorageFixture.session(), versions: versions(), record: recorder.record)
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(120)
        while !condition() {
            try #require(ContinuousClock.now < deadline)
            try await Task.sleep(for: .milliseconds(10))
        }
    }
}

@MainActor
private final class FakeRecorder {
    var held: Set<Int> = []
    var broken: Set<Int> = []
    private(set) var started: [(step: Int, seed: UInt64)] = []
    private(set) var finished: [Int] = []
    private(set) var cancelled: [Int] = []
    private let lengths: [Int: Int]

    init(lengths: [Int: Int] = [:]) {
        self.lengths = lengths
    }

    func record(_ version: WatchVersion, seed: UInt64, clip: WatchClip) async throws {
        started.append((version.step, seed))
        if broken.contains(version.step) { throw CocoaError(.fileReadCorruptFile) }
        clip.restart()
        let length = lengths[version.step] ?? 30
        for step in 0..<length {
            while held.contains(version.step), step == 10 {
                do {
                    try await Task.sleep(for: .milliseconds(5))
                } catch {
                    cancelled.append(version.step)
                    throw error
                }
            }
            let ending: WatchEnding? =
                step < length - 1 ? nil : version.step == 6_000 ? .timeLimit : .over
            clip.add(WatchFrame(picture: CartPoleSnapshot.zero, score: Double(step)), ending: ending)
        }
        finished.append(version.step)
    }
}
