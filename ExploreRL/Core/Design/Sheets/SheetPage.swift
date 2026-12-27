import SwiftUI

/// A tall sheet with a large title, a close button and an optional floating main action.
struct SheetPage<Content: View, Actions: View>: View {
    let title: String
    let detail: String?
    let content: Content
    let actions: Actions
    @Environment(\.dismiss) private var dismiss

    init(
        _ title: String, detail: String? = nil, @ViewBuilder content: () -> Content,
        @ViewBuilder actions: () -> Actions
    ) {
        self.title = title
        self.detail = detail
        self.content = content()
        self.actions = actions()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    SheetHeader(title: title, detail: detail) { dismiss() }
                    content
                }
                .padding(.horizontal, AppLayout.spacing)
                .padding(.bottom, AppLayout.sectionSpacing)
                .frame(maxWidth: 640)
                .frame(minWidth: 0, maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(AppColor.paper)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if Actions.self != EmptyView.self {
                    HStack(spacing: 10) { actions }
                        .environment(\.floatsCapsuleActions, true)
                        .padding(AppLayout.spacing)
                        .frame(maxWidth: 640)
                }
            }
            #if os(iOS)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") { dismiss() }
                            .tint(.primary)
                    }
                }
            #endif
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationContentInteraction(.scrolls)
        #if os(macOS)
            .frame(minWidth: 460, idealWidth: 520, minHeight: 480, idealHeight: 620)
        #endif
    }
}

extension SheetPage where Actions == EmptyView {
    init(_ title: String, detail: String? = nil, @ViewBuilder content: () -> Content) {
        self.init(title, detail: detail, content: content, actions: { EmptyView() })
    }
}

private struct SheetHeader: View {
    let title: String
    let detail: String?
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top) {
                Text(title)
                    .font(.app(.largeTitle).bold())
                    .foregroundStyle(AppColor.ink)
                    .accessibilityAddTraits(.isHeader)
                #if os(macOS)
                    Spacer(minLength: 12)
                    SheetCloseButton(action: onClose)
                #endif
            }
            if let detail {
                Text(detail)
                    .foregroundStyle(AppColor.secondaryInk)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 8)
        #if os(macOS)
            .padding(.top, 28)
        #endif
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
