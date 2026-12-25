import Gymnazo
import GymnazoRealityKit
import SwiftUI

struct MetroRunnerPreview: View {
    let snapshot: MetroRunnerSnapshot
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.previewTopBleed) private var topBleed

    var body: some View {
        VStack(alignment: .leading, spacing: AppLayout.compactSpacing) {
            if showsHUDAbove {
                MetroRunnerHUD(snapshot: snapshot)
            }
            EnvPreviewFrame(baseSize: CGSize(width: 720, height: 500)) {
                MetroRunner3DView(snapshot: snapshot)
                    .bleedsIntoStage()
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Metro Run simulation")
                    .accessibilityValue(
                        "Lane \(Int((snapshot.x / 20 + 1).rounded()) + 1), distance \(Int(snapshot.distance)), \(snapshot.coins) coins, \(snapshot.dead ? "crashed" : "running")"
                    )
            }
            .overlay(alignment: topBleed == nil ? .topLeading : .bottomLeading) {
                if !showsHUDAbove {
                    MetroRunnerHUD(snapshot: snapshot)
                        .padding(topBleed == nil ? 0 : 10)
                        .dynamicTypeSize(...(topBleed == nil ? .accessibility5 : .xxLarge))
                }
            }
        }
    }

    private var showsHUDAbove: Bool { dynamicTypeSize.isAccessibilitySize && topBleed == nil }
}
