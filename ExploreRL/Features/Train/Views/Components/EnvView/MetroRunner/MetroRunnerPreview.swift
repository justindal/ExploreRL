import Gymnazo
import GymnazoRealityKit
import SwiftUI

struct MetroRunnerPreview: View {
    let snapshot: MetroRunnerSnapshot
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: AppLayout.compactSpacing) {
            if dynamicTypeSize.isAccessibilitySize {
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
            .overlay(alignment: .topLeading) {
                if !dynamicTypeSize.isAccessibilitySize {
                    MetroRunnerHUD(snapshot: snapshot)
                }
            }
        }
    }
}
