import Gymnazo
import GymnazoRealityKit
import SwiftUI

struct CarRacingPreview: View {
    let snapshot: CarRacingSnapshot
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: AppLayout.compactSpacing) {
            if dynamicTypeSize.isAccessibilitySize {
                CarRacingHUD(snapshot: snapshot)
            }
            EnvPreviewFrame(baseSize: CGSize(width: 600, height: 400)) {
                CarRacing3DView(snapshot: snapshot)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Car Racing simulation")
                    .accessibilityValue(
                        "Speed \(Int(snapshot.trueSpeed)), \(SteeringReading(angle: snapshot.steeringAngle).accessibilityLabel)")
            }
            .overlay(alignment: .topLeading) {
                if !dynamicTypeSize.isAccessibilitySize {
                    CarRacingHUD(snapshot: snapshot)
                }
            }
        }
    }
}
