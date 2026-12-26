import SwiftUI

struct PlayCapsuleButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.app(.subheadline).weight(.semibold))
                .foregroundStyle(AppColor.paper)
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(AppColor.brand, in: .capsule)
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
