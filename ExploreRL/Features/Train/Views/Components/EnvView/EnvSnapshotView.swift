import Gymnazo
import SwiftUI

struct EnvSnapshotView: View {
    let snapshot: any Sendable

    var body: some View {
        switch snapshot {
        case let snapshot as MetroRunnerSnapshot: MetroRunnerPreview(snapshot: snapshot)
        case let snapshot as CarRacingSnapshot: CarRacingPreview(snapshot: snapshot)
        case let snapshot as FrozenLakeRenderSnapshot: scaled { FrozenLakeCanvasView(snapshot: snapshot) }
        case let snapshot as BlackjackRenderSnapshot: scaled { BlackjackCanvasView(snapshot: snapshot) }
        case let snapshot as CliffWalkingRenderSnapshot:
            scaled { CliffWalkingCanvasView(snapshot: snapshot) }
        case let snapshot as TaxiRenderSnapshot: scaled { TaxiCanvasView(snapshot: snapshot) }
        case let snapshot as CartPoleSnapshot: scaled { CartPoleView(snapshot: snapshot) }
        case let snapshot as PendulumSnapshot: scaled { PendulumView(snapshot: snapshot) }
        case let snapshot as AcrobotSnapshot: scaled { AcrobotView(snapshot: snapshot) }
        case let snapshot as MountainCarSnapshot: scaled { MountainCarView(snapshot: snapshot) }
        case let snapshot as LunarLanderSnapshot: scaled { LunarLanderView(snapshot: snapshot) }
        case let snapshot as FlappyBirdSnapshot: scaled { FlappyBirdView(snapshot: snapshot) }
        case let snapshot as SnakeSnapshot: scaled { SnakeView(snapshot: snapshot) }
        case let snapshot as TwentyFortyEightSnapshot:
            scaled { TwentyFortyEightView(snapshot: snapshot) }
        case let snapshot as FallingBlocksSnapshot: scaled { FallingBlocksView(snapshot: snapshot) }
        case let snapshot as MinesweeperSnapshot: scaled { MinesweeperView(snapshot: snapshot) }
        case let snapshot as KeyDoorSnapshot: scaled { KeyDoorView(snapshot: snapshot) }
        case let snapshot as DroneSnapshot: scaled { DroneView(snapshot: snapshot) }
        case let snapshot as BrickBreakerSnapshot: scaled { BrickBreakerView(snapshot: snapshot) }
        default:
            ContentUnavailableView(
                "Renderer Not Implemented", systemImage: "questionmark.square.dashed")
        }
    }

    private func scaled(@ViewBuilder _ content: () -> some View) -> some View {
        FixedSizeEnvWrapper(baseSize: Self.size(of: snapshot), content: content)
    }

    static func size(of snapshot: any Sendable) -> CGSize {
        switch snapshot {
        case is MetroRunnerSnapshot: MetroRunnerPreview.size
        case let snapshot as FrozenLakeRenderSnapshot:
            CGSize(width: Double(snapshot.cols) * 100, height: Double(snapshot.rows) * 100)
        case is BlackjackRenderSnapshot: CGSize(width: 600, height: 500)
        case is CliffWalkingRenderSnapshot: CGSize(width: 640, height: 240)
        case is TaxiRenderSnapshot: CGSize(width: 340, height: 360)
        case is AcrobotSnapshot: CGSize(width: 500, height: 500)
        case is PendulumSnapshot, is SnakeSnapshot, is TwentyFortyEightSnapshot,
            is FallingBlocksSnapshot, is KeyDoorSnapshot, is DroneSnapshot:
            CGSize(width: 400, height: 400)
        case let snapshot as MinesweeperSnapshot:
            CGSize(width: Double(snapshot.width) * 50 + 40, height: Double(snapshot.height) * 50 + 66)
        default: CGSize(width: 600, height: 400)
        }
    }
}
