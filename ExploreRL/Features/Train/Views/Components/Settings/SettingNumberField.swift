import SwiftUI

struct SettingNumberField: View {
    let title: String
    let value: Double?
    var style = SettingNumberStyle.plain
    var prompt = ""
    var alignment = TextAlignment.trailing
    var isLive = false
    var showsAlternateText = false
    let onCommit: (Double) -> Void
    var onEditing: (Bool) -> Void = { _ in }
    @State private var draft: String?
    @State private var selection: TextSelection?
    @FocusState private var isFocused: Bool

    var body: some View {
        let layout = alignment == .center
            ? AnyLayout(VStackLayout(spacing: 0))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        layout {
            field
            if let alternateText {
                Text(alternateText)
                    .font(.app(alignment == .center ? .caption2 : .subheadline))
                    .fontWeight(.regular)
                    .foregroundStyle(AppColor.secondaryInk)
                    .monospacedDigit()
                    .lineLimit(1)
                    .accessibilityHidden(true)
            }
        }
    }

    private var field: some View {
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
                .toolbar {
                    ToolbarItemGroup(placement: .keyboard) {
                        if isFocused, showsAlternateText, style == .plain {
                            Spacer()
                            Button("e−", action: enterExponent)
                                .fontWeight(.semibold)
                                .foregroundStyle(AppColor.ink)
                                .accessibilityLabel("Times ten to the minus")
                        }
                    }
                }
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

    private var alternateText: String? {
        showsAlternateText ? style.alternateText(for: draft ?? value.map(style.text) ?? "") : nil
    }

    private func enterExponent() {
        var number = draft ?? ""
        if case .selection(let range) = selection?.indices, !range.isEmpty { number = "" }
        guard !number.localizedCaseInsensitiveContains("e") else { return }
        let entry = (number.isEmpty ? "1" : number) + "e-"
        draft = entry
        selection = TextSelection(insertionPoint: entry.endIndex)
    }

    private func commit() {
        guard let draft else { return }
        self.draft = nil
        guard draft != entryText(value), let number = style.value(of: draft) else { return }
        onCommit(number)
    }
}
