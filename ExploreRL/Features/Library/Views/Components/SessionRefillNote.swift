import SwiftUI

/// Explains why an agent without replay data takes a while before it learns again.
struct SessionRefillNote: View {
    var body: some View {
        Label(
            "This agent's replay data isn't on this \(DeviceKind.current.rawValue). If you keep training it, it plays for a while to collect new data before it learns again.",
            systemImage: "arrow.clockwise"
        )
        .font(.app(.subheadline))
        .foregroundStyle(AppColor.secondaryInk)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
