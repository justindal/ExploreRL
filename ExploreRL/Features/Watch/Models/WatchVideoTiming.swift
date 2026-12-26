/// Which steps of a recording go into the video, and for how long each one shows.
struct WatchVideoTiming: Equatable {
    static let maximumSeconds = 30.0
    static let endingSeconds = 1.5
    static let maximumRate = 30.0
    static let minimumRate = 20.0

    let framesPerSecond: Int
    let repeats: Int
    let indices: [Int]
    let endingFrames: Int

    init(length: Int, stepsPerSecond: Double) {
        let stride = max(1, Int((stepsPerSecond / Self.maximumRate).rounded(.up)))
        let rate = stepsPerSecond / Double(stride)
        repeats = max(1, Int((Self.minimumRate / rate).rounded(.up)))
        framesPerSecond = max(1, Int((rate * Double(repeats)).rounded()))
        let last = min(length, Int(stepsPerSecond * Self.maximumSeconds)) - 1
        var indices = Array(Swift.stride(from: 0, through: max(0, last), by: stride))
        if let shown = indices.last, shown < last { indices.append(last) }
        self.indices = indices
        endingFrames = Int(Self.endingSeconds * Double(framesPerSecond))
    }

    var seconds: Double {
        Double(indices.count * repeats + endingFrames) / Double(framesPerSecond)
    }
}
