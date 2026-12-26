import SwiftUI

struct SolvedBadge: View {
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            SolvedMark().accessibilityHidden(true)
            Text("Solved")
        }
        .font(.app(.subheadline).weight(.semibold))
        .foregroundStyle(color)
        .padding(.horizontal, 11)
        .padding(.vertical, 5)
        .background(color.opacity(0.16), in: .capsule)
        .fixedSize()
    }
}
