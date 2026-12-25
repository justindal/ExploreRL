import SwiftUI

struct AlgorithmChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.app(.footnote).weight(.semibold))
            .foregroundStyle(AppColor.ink)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(AppColor.ink.opacity(0.07), in: .capsule)
            .fixedSize()
    }
}
