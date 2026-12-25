import Gymnazo
import GymnazoRealityKit
import SwiftUI

struct CarRacingPreview: View {
    let snapshot: CarRacingSnapshot
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.previewTopBleed) private var topBleed

    var body: some View {
        VStack(alignment: .leading, spacing: AppLayout.compactSpacing) {
            if showsHUDAbove {
                CarRacingHUD(snapshot: snapshot)
            }
            EnvPreviewFrame(baseSize: CGSize(width: 600, height: 400)) {
                CarRacing3DView(snapshot: snapshot)
                    .bleedsIntoStage()
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Car Racing simulation")
                    .accessibilityValue(
                        "Speed \(Int(snapshot.trueSpeed)), \(SteeringReading(angle: snapshot.steeringAngle).accessibilityLabel)")
            }
            .overlay(alignment: topBleed == nil ? .topLeading : .bottomLeading) {
                if !showsHUDAbove {
                    CarRacingHUD(snapshot: snapshot)
                        .padding(topBleed == nil ? 0 : 10)
                        .dynamicTypeSize(...(topBleed == nil ? .accessibility5 : .xxLarge))
                }
            }
        }
    }

    private var showsHUDAbove: Bool { dynamicTypeSize.isAccessibilitySize && topBleed == nil }
}
