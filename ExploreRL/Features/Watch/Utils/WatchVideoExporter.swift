import SwiftUI

enum WatchVideoExportError: LocalizedError {
    case notDrawn

    var errorDescription: String? { "The video couldn't be drawn." }
}

/// Turns a recording into a video file.
struct WatchVideoExporter {
    static let size = CGSize(width: 360, height: 640)
    static let scale = 3.0

    static var directory: URL {
        .temporaryDirectory.appending(path: "ExploreRL-Clips", directoryHint: .isDirectory)
    }

    let recording: WatchRecording
    let title: String
    let palette: PlayPalette
    let colorScheme: ColorScheme

    func export(onProgress: (Double) -> Void) async throws -> URL {
        let timing = WatchVideoTiming(
            length: recording.lanes.map(\.clip.count).max() ?? 0,
            stepsPerSecond: recording.stepsPerSecond)
        let url = Self.directory.appending(path: "\(fileName).mp4")
        Self.removeOldVideos()
        let writer = WatchVideoWriter(url: url, framesPerSecond: timing.framesPerSecond)
        let replays = try await makeReplays()
        var last: CGImage?
        for (count, index) in timing.indices.enumerated() {
            try Task.checkCancellation()
            let image = try draw(await lanes(at: index, replays: replays))
            try await writer.append(image, repeats: timing.repeats)
            last = image
            onProgress(Double(count + 1) / Double(timing.indices.count))
        }
        if let last { try await writer.append(last, repeats: timing.endingFrames) }
        try await writer.finish()
        try Task.checkCancellation()
        return url
    }

    static func removeOldVideos() {
        try? FileManager.default.removeItem(at: directory)
    }

    private func draw(_ lanes: [WatchLane]) throws -> CGImage {
        try autoreleasepool {
            let renderer = ImageRenderer(
                content: WatchVideoFrame(title: title, lanes: lanes)
                    .frame(width: Self.size.width, height: Self.size.height)
                    .environment(\.playPalette, palette)
                    .environment(\.colorScheme, colorScheme)
                    .environment(\.dynamicTypeSize, .large))
            renderer.scale = Self.scale
            renderer.isOpaque = true
            guard let image = renderer.cgImage else { throw WatchVideoExportError.notDrawn }
            return image
        }
    }

    private func lanes(at index: Int, replays: [MetroRunnerReplay]) async throws -> [WatchLane] {
        var lanes: [WatchLane] = []
        for (position, lane) in recording.lanes.enumerated() {
            var shown = WatchLane(
                position: position, version: lane.version, clip: lane.clip, index: index)
            if replays.indices.contains(position), let frame = shown.frame,
                let image = try await replays[position].image(at: index)
            {
                shown.frame = WatchFrame(picture: WatchImage(image: image), score: frame.score)
            }
            lanes.append(shown)
        }
        return lanes
    }

    private func makeReplays() async throws -> [MetroRunnerReplay] {
        guard recording.session.environmentID == MetroRunnerSettings.id else { return [] }
        var replays: [MetroRunnerReplay] = []
        for lane in recording.lanes {
            let environment = try await SessionEnvironment.make(
                for: recording.session, seed: recording.seed)
            replays.append(
                try MetroRunnerReplay(environment: environment, actions: lane.clip.actions))
        }
        return replays
    }

    private var fileName: String {
        let name = recording.session.name
            .components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>").union(.controlCharacters))
            .joined(separator: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return "\(name.isEmpty ? "Agent" : String(name.prefix(80))) learning"
    }
}
