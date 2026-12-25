import SwiftUI

struct EnvironmentSearchField: View {
    @Binding var text: String
    let onFocus: () -> Void
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppColor.secondaryInk)
                .accessibilityHidden(true)
            TextField("Search environments", text: $text)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($isFocused)
            if !text.isEmpty {
                Button("Clear search", systemImage: "xmark.circle.fill") { text = "" }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .foregroundStyle(AppColor.secondaryInk)
            }
        }
        .font(.app(.body))
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
        .background(AppColor.surface, in: .capsule)
        .contentShape(.capsule)
        .onTapGesture { isFocused = true }
        .onChange(of: isFocused) { _, isFocused in
            if isFocused { onFocus() }
        }
    }
}
