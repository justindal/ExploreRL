import Gymnazo
import GymnazoRealityKit
import SwiftUI

struct MetroRunnerPreview: View {
    let snapshot: MetroRunnerSnapshot
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.isStagePreview) private var isStagePreview

    var body: some View {
        VStack(alignment: .leading, spacing: AppLayout.compactSpacing) {
            if showsHUDAbove {
                MetroRunnerHUD(snapshot: snapshot)
            }
            EnvPreviewFrame(baseSize: CGSize(width: 720, height: 500)) {
                MetroRunner3DView(snapshot: snapshot)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Metro Run simulation")
                    .accessibilityValue(
                        "Lane \(Int((snapshot.x / 20 + 1).rounded()) + 1), distance \(Int(snapshot.distance)), \(snapshot.coins) coins, \(snapshot.dead ? "crashed" : "running")"
                    )
            }
            .overlay(alignment: isStagePreview ? .bottomLeading : .topLeading) {
                if !showsHUDAbove {
                    MetroRunnerHUD(snapshot: snapshot)
                        .padding(isStagePreview ? 10 : 0)
                        .dynamicTypeSize(...(isStagePreview ? .xxLarge : .accessibility5))
                }
            }
        }
    }

    private var showsHUDAbove: Bool { dynamicTypeSize.isAccessibilitySize && !isStagePreview }
}
