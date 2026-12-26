import Gymnazo
import GymnazoRealityKit
import SwiftUI

struct CarRacingPreview: View {
    let snapshot: CarRacingSnapshot
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.isStagePreview) private var isStagePreview
    @Environment(\.showsPreviewHUD) private var showsHUD

    var body: some View {
        VStack(alignment: .leading, spacing: AppLayout.compactSpacing) {
            if showsHUDAbove {
                CarRacingHUD(snapshot: snapshot)
            }
            EnvPreviewFrame(baseSize: CGSize(width: 600, height: 400)) {
                CarRacing3DView(snapshot: snapshot)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Car Racing simulation")
                    .accessibilityValue(
                        "Speed \(Int(snapshot.trueSpeed)), \(SteeringReading(angle: snapshot.steeringAngle).accessibilityLabel)")
            }
            .overlay(alignment: isStagePreview ? .bottomLeading : .topLeading) {
                if showsHUD, !showsHUDAbove {
                    CarRacingHUD(snapshot: snapshot)
                        .padding(isStagePreview ? 10 : 0)
                        .dynamicTypeSize(...(isStagePreview ? .xxLarge : .accessibility5))
                }
            }
        }
    }

    private var showsHUDAbove: Bool {
        showsHUD && dynamicTypeSize.isAccessibilitySize && !isStagePreview
    }
}
