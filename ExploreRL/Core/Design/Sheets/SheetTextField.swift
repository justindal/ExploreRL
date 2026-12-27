import SwiftUI

/// A one-line text field on a quiet rounded background, with a button that clears it.
struct SheetTextField: View {
    let title: String
    @Binding var text: String
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            TextField(title, text: $text)
                .textFieldStyle(.plain)
                .foregroundStyle(AppColor.ink)
                .submitLabel(.done)
                .focused($isFocused)
            if !text.isEmpty {
                Button("Clear", systemImage: "xmark.circle.fill") {
                    text = ""
                    isFocused = true
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.plain)
                .foregroundStyle(AppColor.secondaryInk)
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 52)
        .background(AppColor.ink.opacity(0.08), in: .rect(cornerRadius: 16, style: .continuous))
        .contentShape(.rect)
        .onTapGesture { isFocused = true }
    }
}
