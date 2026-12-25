import Gymnazo
import SwiftUI

struct CarRacingHUD: View {
    let snapshot: CarRacingSnapshot
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 12))
        layout {
            Text("Speed \(Int(snapshot.trueSpeed))")
            Label {
                Text(steering.label)
            } icon: {
                Image(systemName: "steeringwheel")
                    .rotationEffect(.degrees(Double(-steering.degrees)))
            }
        }
        .previewHUDStyle()
    }

    private var steering: SteeringReading { SteeringReading(angle: snapshot.steeringAngle) }
}
