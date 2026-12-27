import SwiftUI

struct FAQRow: View {
    let item: FAQItem
    let isOpen: Bool
    let viewModel: SettingsViewModel
    let onToggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onToggle) {
                HStack(spacing: 12) {
                    Text(item.question)
                        .fontWeight(isOpen ? .semibold : .regular)
                        .foregroundStyle(AppColor.ink)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down")
                        .font(.app(.footnote).weight(.semibold))
                        .foregroundStyle(AppColor.secondaryInk)
                        .rotationEffect(.degrees(isOpen ? -180 : 0))
                        .accessibilityHidden(true)
                }
                .padding(.vertical, 12)
                .frame(minHeight: 52)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityValue(isOpen ? "Expanded" : "Collapsed")
            if isOpen {
                answer
                    .transition(.opacity)
            }
        }
        .clipped()
    }

    private var answer: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(item.answer)
                .foregroundStyle(AppColor.secondaryInk)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            if item.hasAppFilesAction {
                #if os(macOS)
                    Button("Show in Finder", action: viewModel.openAppFiles)
                        .buttonStyle(.quietCapsuleAction)
                        .fixedSize()
                #else
                    Text("In the Files app: On My \(DeviceKind.current.rawValue), ExploreRL")
                        .font(.app(.subheadline).weight(.medium))
                        .foregroundStyle(AppColor.ink)
                #endif
            }
        }
        .font(.app(.subheadline))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 16)
    }
}
