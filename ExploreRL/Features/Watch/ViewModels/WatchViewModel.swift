import Foundation

@Observable
final class WatchViewModel {
    enum Phase: Equatable {
        case preparing
        case playing
        case paused
        case finished
    }

    typealias Record = @MainActor (WatchVersion, UInt64, WatchClip) async throws -> Void

    static let laneCount = 3

    let session: SavedSession
    let versions: [WatchVersion]
    private(set) var lanes: [WatchLane] = []
    private(set) var phase = Phase.preparing
    private(set) var stepsPerSecond = 30.0
    private(set) var seed: UInt64 = 0

    private let record: Record
    private var middle: Int
    private var position = 0
    private var clips: [WatchVersion.ID: WatchClip] = [:]
    private var failures: [WatchVersion.ID: String] = [:]
    private var recordings: [WatchVersion.ID: Task<Void, Never>] = [:]
    private var stoppedRecordings: [WatchVersion.ID: Task<Void, Never>] = [:]
    private var clock: Task<Void, Never>?
    private var isActive = true

    init(session: SavedSession, versions: [WatchVersion]? = nil, record: Record? = nil) {
        self.session = session
        self.versions = versions ?? session.watchVersions()
        self.record = record ?? { try await WatchRecorder.record($0, of: session, seed: $1, in: $2) }
        middle = self.versions.count / 2
    }

    // MARK: Versions

    /// The versions that the panel in the middle can show.
    var choices: [WatchVersion] {
        versions.count > Self.laneCount ? Array(versions.dropFirst().dropLast()) : []
    }

    var shownVersions: [WatchVersion] {
        guard versions.count >= Self.laneCount else { return versions }
        return [versions[0], versions[middle], versions[versions.count - 1]]
    }

    func choose(_ version: WatchVersion) {
        guard choices.contains(version), let index = versions.firstIndex(of: version),
            index != middle
        else { return }
        let previous = versions[middle]
        middle = index
        if clips[previous.id]?.ending == nil {
            recordings.removeValue(forKey: previous.id)?.cancel()
            clips[previous.id] = nil
        }
        startRecordings()
        replay()
    }

    // MARK: Recording

    func open(stepsPerSecond: Double? = nil) async {
        if let stepsPerSecond {
            self.stepsPerSecond = stepsPerSecond
        } else {
            self.stepsPerSecond = await WatchRecorder.stepsPerSecond(for: session)
        }
        startOver()
    }

    func startOver(seed: UInt64 = .random(in: .min ... .max)) {
        stopRecordings()
        self.seed = seed
        clips = [:]
        failures = [:]
        startRecordings()
        replay()
    }

    private func startRecordings() {
        guard isActive else { return }
        for version in shownVersions
        where recordings[version.id] == nil && failures[version.id] == nil {
            let clip = clips[version.id] ?? makeClip()
            clips[version.id] = clip
            guard clip.ending == nil else { continue }
            let previous = stoppedRecordings.removeValue(forKey: version.id)
            recordings[version.id] = Task { [record, seed] in
                await previous?.value
                do {
                    try Task.checkCancellation()
                    try await record(version, seed, clip)
                } catch {
                    guard !Task.isCancelled, clips[version.id] === clip else { return }
                    failures[version.id] = error.localizedDescription
                }
                guard !Task.isCancelled else { return }
                recordings[version.id] = nil
            }
        }
    }

    private func stopRecordings() {
        for (id, task) in recordings {
            task.cancel()
            stoppedRecordings[id] = task
        }
        recordings = [:]
    }

    private func makeClip() -> WatchClip {
        WatchClip(limit: Int(stepsPerSecond * WatchSpeed.maximumSeconds))
    }

    /// What a video of this start needs, or `nil` while an agent is still playing.
    var finishedRecording: WatchRecording? {
        let shown = shownVersions
        guard shown.allSatisfy({ recordings[$0.id] == nil }) else { return nil }
        let lanes = shown.compactMap { version in
            clips[version.id].map { WatchRecording.Lane(version: version, clip: $0) }
        }
        guard lanes.count == shown.count, lanes.allSatisfy({ $0.clip.ending != nil })
        else { return nil }
        return WatchRecording(
            session: session, seed: seed, stepsPerSecond: stepsPerSecond, lanes: lanes)
    }

    // MARK: Playing

    func replay() {
        position = 0
        phase = .preparing
        updateLanes()
        startClock()
    }

    func pause() {
        guard phase == .playing || phase == .preparing else { return }
        phase = .paused
        clock?.cancel()
        clock = nil
    }

    func resume() {
        guard phase == .paused else { return }
        phase = .preparing
        startClock()
    }

    func setActive(_ active: Bool) {
        isActive = active
        if active {
            startRecordings()
            startClock()
        } else {
            stopRecordings()
            clock?.cancel()
            clock = nil
        }
    }

    func close() {
        clock?.cancel()
        clock = nil
        stopRecordings()
    }

    private func startClock() {
        clock?.cancel()
        guard isActive, phase == .preparing || phase == .playing else { return }
        let stepLength = 1 / stepsPerSecond
        clock = Task { [weak self] in
            var clock = StepClock()
            while !Task.isCancelled {
                guard (try? await clock.waitForNextStep(every: stepLength)) != nil else { return }
                guard self?.advance() == true else { return }
            }
        }
    }

    /// Moves every panel on by one step, or waits until all agents have played far enough.
    ///
    /// Returns whether there is more to show.
    func advance() -> Bool {
        switch phase {
        case .paused, .finished:
            return false
        case .preparing:
            guard hasFrames(until: position + Int(stepsPerSecond * WatchSpeed.bufferSeconds)) else {
                updateLanes()
                return true
            }
            phase = .playing
            updateLanes()
            return true
        case .playing:
            guard hasFrames(until: position + 1) else { return true }
            position += 1
            updateLanes()
            guard lanes.allSatisfy(\.isDone) else { return true }
            phase = .finished
            return false
        }
    }

    private func hasFrames(until index: Int) -> Bool {
        shownVersions.allSatisfy { version in
            guard failures[version.id] == nil, let clip = clips[version.id] else {
                return failures[version.id] != nil
            }
            return clip.ending != nil || clip.count > index
        }
    }

    private func updateLanes() {
        lanes = shownVersions.enumerated().map { index, version in
            WatchLane(
                position: index, version: version, clip: clips[version.id], index: position,
                failure: failures[version.id])
        }
    }
}
