import SwiftUI

struct SettingNumberField: View {
    let title: String
    let value: Double?
    var style = SettingNumberStyle.plain
    var prompt = ""
    var alignment = TextAlignment.trailing
    var isLive = false
    let onCommit: (Double) -> Void
    var onEditing: (Bool) -> Void = { _ in }
    @State private var draft: String?
    @State private var selection: TextSelection?
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(title, text: text, selection: $selection, prompt: Text(prompt))
            .textFieldStyle(.plain)
            .labelsHidden()
            .accessibilityLabel(title)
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
                    let entry = entryText(value)
                    draft = entry
                    selection = TextSelection(range: entry.startIndex..<entry.endIndex)
                } else {
                    commit()
                }
                onEditing(focused)
            }
            .onChange(of: value) { _, value in
                if isFocused { draft = entryText(value) }
            }
            .onDisappear(perform: commit)
    }

    private var text: Binding<String> {
        Binding(
            get: { draft ?? value.map(style.text) ?? "" },
            set: {
                guard isFocused else { return }
                draft = $0
                if isLive, let number = style.value(of: $0) { onCommit(number) }
            })
    }

    private func entryText(_ value: Double?) -> String { value.map(style.entryText) ?? "" }

    private func commit() {
        guard let draft else { return }
        self.draft = nil
        guard draft != entryText(value), let number = style.value(of: draft) else { return }
        onCommit(number)
    }
}
