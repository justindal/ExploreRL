import SwiftUI

struct UnreadableSessionRow: View {
    let session: UnreadableSession
    let onShare: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "exclamationmark.triangle")
                .font(.app(.title2))
                .foregroundStyle(AppColor.secondaryInk)
                .frame(width: 60, height: 60)
                .background(
                    AppColor.ink.opacity(0.08), in: .rect(cornerRadius: 15, style: .continuous)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(session.name)
                        .font(.app(.headline))
                        .foregroundStyle(AppColor.ink)
                    Text(session.reason.localizedDescription)
                        .font(.app(.subheadline))
                        .foregroundStyle(AppColor.secondaryInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)

                HStack(spacing: 10) {
                    button("Share", color: AppColor.ink, action: onShare)
                    button("Delete", color: AppColor.declining, action: onDelete)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func button(
        _ title: LocalizedStringKey, color: Color, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.app(.subheadline).weight(.semibold))
                .foregroundStyle(color)
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(AppColor.ink.opacity(0.08), in: .capsule)
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title) + Text(verbatim: " \(session.name)"))
    }
}
