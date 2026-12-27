import SwiftUI

/// A short sheet that is as tall as its content, with its title and close button on one line.
struct FittedSheet<Content: View>: View {
    let title: String
    let detail: String?
    let lockNote: String?
    let content: Content
    @State private var height = 420.0
    @Environment(\.dismiss) private var dismiss

    init(
        _ title: String, detail: String? = nil, lockNote: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.detail = detail
        self.lockNote = lockNote
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                content
            }
            .padding(.horizontal, AppLayout.spacing)
            .padding(.top, 28)
            .padding(.bottom, AppLayout.spacing)
            .frame(minWidth: 0, maxWidth: .infinity)
            .onGeometryChange(for: Double.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .background(AppColor.paper)
        .presentationBackground(AppColor.paper)
        .presentationDetents([.height(height)])
        .presentationSizing(.form.fitted(horizontal: false, vertical: true))
        .presentationDragIndicator(.visible)
        #if os(macOS)
            .frame(width: 440, height: min(640, height))
        #else
            .frame(idealWidth: 400, idealHeight: height)
        #endif
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.app(.title2).bold())
                    .foregroundStyle(AppColor.ink)
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.app(.footnote).weight(.bold))
                        .foregroundStyle(AppColor.ink)
                        .frame(width: 36, height: 36)
                        .background(AppColor.ink.opacity(0.08), in: .circle)
                        .frame(width: 44, height: 44)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)
                .accessibilityLabel("Close")
            }
            if let detail {
                Text(detail)
                    .foregroundStyle(AppColor.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let lockNote {
                Label(lockNote, systemImage: "lock.fill")
                    .font(.app(.footnote).weight(.medium))
                    .foregroundStyle(AppColor.secondaryInk)
                    .padding(.top, 4)
            }
        }
        .padding(.horizontal, 8)
    }
}
