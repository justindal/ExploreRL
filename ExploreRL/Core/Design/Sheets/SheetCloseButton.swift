import SwiftUI

/// Pass the sheet's own dismiss action. Read inside the sheet's navigation stack, that action has no effect on the Mac.
struct SheetCloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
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
}
