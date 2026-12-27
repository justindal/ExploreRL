import SwiftUI

struct SheetError: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(.app(.subheadline))
            .foregroundStyle(AppColor.declining)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 8)
            .accessibilityElement(children: .combine)
    }
}
