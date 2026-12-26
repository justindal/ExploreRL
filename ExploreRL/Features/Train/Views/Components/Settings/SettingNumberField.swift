import SwiftUI

struct SettingNumberField: View {
    let title: String
    let value: Double
    var style = SettingNumberStyle.plain
    var alignment = TextAlignment.trailing
    let onCommit: (Double) -> Void
    var onEditing: (Bool) -> Void = { _ in }
    @State private var draft: String?
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(title, text: text)
            .textFieldStyle(.plain)
            .labelsHidden()
            .multilineTextAlignment(alignment)
            .monospacedDigit()
            .focused($isFocused)
            .submitLabel(.done)
            #if os(iOS)
                .keyboardType(.numbersAndPunctuation)
                .textInputAutocapitalization(.never)
            #endif
            .autocorrectionDisabled()
            .onSubmit { isFocused = false }
            .onChange(of: isFocused) { _, focused in
                if focused {
                    draft = style.entryText(value)
                } else {
                    commit()
                }
                onEditing(focused)
            }
            .onChange(of: value) { _, value in
                if isFocused { draft = style.entryText(value) }
            }
            .onDisappear(perform: commit)
    }

    private var text: Binding<String> {
        Binding(
            get: { draft ?? style.text(value) },
            set: { if isFocused { draft = $0 } })
    }

    private func commit() {
        guard let draft else { return }
        self.draft = nil
        guard draft != style.entryText(value), let number = style.value(of: draft) else { return }
        onCommit(number)
    }
}
