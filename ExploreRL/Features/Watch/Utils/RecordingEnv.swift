import Gymnazo
import MLX

/// Adds a picture and the score after every step to a clip.
nonisolated struct RecordingEnv: Env {
    var base: any Env
    let clip: WatchClip
    var recordsActions = false
    private var score = 0.0

    init(base: any Env, clip: WatchClip, recordsActions: Bool = false) {
        self.base = base
        self.clip = clip
        self.recordsActions = recordsActions
    }

    var actionSpace: any Space { base.actionSpace }
    var observationSpace: any Space { base.observationSpace }

    var spec: EnvSpec? {
        get { base.spec }
        set { base.spec = newValue }
    }

    var renderMode: RenderMode? {
        get { base.renderMode }
        set { base.renderMode = newValue }
    }

    var unwrapped: any Env { base.unwrapped }

    mutating func reset(seed: UInt64?, options: EnvOptions?) throws -> Reset {
        let reset = try base.reset(seed: seed, options: options)
        score = 0
        clip.restart()
        try record()
        return reset
    }

    mutating func step(_ action: MLXArray) throws -> Step {
        let step = try base.step(action)
        score += step.reward
        try record(
            action: recordsActions
                ? action.asType(.int32).reshaped([-1]).asArray(Int32.self).first.map(Int.init) : nil,
            ending: step.terminated ? .over : step.truncated ? .timeLimit : nil)
        return step
    }

    func render() throws -> RenderOutput? { try base.render() }

    mutating func close() { base.close() }

    private func record(action: Int? = nil, ending: WatchEnding? = nil) throws {
        guard case .other(let picture)? = try base.render() else {
            throw GymnazoError.invalidState("This environment has no picture.")
        }
        clip.add(WatchFrame(picture: picture, score: score), action: action, ending: ending)
    }
}
