import Gymnazo
import MLX

actor PlayLane {
    private var environment: any Env

    init(game: PlayGame) {
        environment = game.makeEnvironment()
    }

    func reset(seed: UInt64) throws -> PlayFrame {
        let reset = try environment.reset(seed: seed, options: nil)
        return try frame(reset.obs, actionMask: reset.actionMask, isOver: false)
    }

    func step(_ action: Int) throws -> PlayFrame {
        let step = try environment.step(MLXArray(Int32(action)))
        return try frame(
            step.obs, actionMask: step.actionMask, isOver: step.terminated || step.truncated)
    }

    private func frame(
        _ observation: MLXArray, actionMask: [Bool]?, isOver: Bool
    ) throws -> PlayFrame {
        guard let picture = PlayPicture(try environment.render()) else {
            throw GymnazoError.invalidState("This game has no picture.")
        }
        return PlayFrame(
            picture: picture, observation: observation.asArray(Float.self), actionMask: actionMask,
            isOver: isOver)
    }
}
