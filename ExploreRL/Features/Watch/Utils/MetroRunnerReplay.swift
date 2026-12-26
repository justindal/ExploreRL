import CoreGraphics
import Gymnazo
import MLX

/// Draws a recorded Metro Run again as flat pictures, because its 3D view can't go into a video.
actor MetroRunnerReplay {
    private var environment: any Env
    private let actions: [Int]
    private var position = 0

    init(environment: sending any Env, actions: [Int]) throws {
        self.actions = actions
        var environment = environment
        environment.renderMode = .rgbArray
        _ = try environment.reset(seed: nil, options: nil)
        self.environment = environment
    }

    /// The picture after `index` steps. Ask for the steps in order.
    func image(at index: Int) throws -> CGImage? {
        while position < min(index, actions.count) {
            _ = try environment.step(MLXArray(Int32(actions[position])))
            position += 1
        }
        return try environment.render()?.image
    }
}
