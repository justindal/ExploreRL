import SwiftUI

struct AcknowledgementRow: View {
    let item: Acknowledgement

    var body: some View {
        if let url = item.url {
            Link(destination: url) { label(isLink: true) }
                .buttonStyle(.plain)
        } else {
            label(isLink: false)
        }
    }

    private func label(isLink: Bool) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(item.name)
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Text(item.description)
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            if isLink {
                Image(systemName: "arrow.up.right")
                    .font(.app(.footnote).weight(.semibold))
                    .foregroundStyle(AppColor.secondaryInk)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 14)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
