import CoreGraphics
import Foundation
import Gymnazo

/// Encodes video frames away from the main thread.
actor WatchVideoWriter {
    private let writer: MP4VideoWriter

    init(url: URL, framesPerSecond: Int) {
        writer = MP4VideoWriter(url: url, fps: framesPerSecond)
    }

    func append(_ image: CGImage, repeats: Int) throws {
        for _ in 0..<repeats { try writer.append(image) }
    }

    func finish() throws {
        try writer.finish()
    }
}
