import SwiftUI

struct SessionChartsNotice: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "exclamationmark.triangle")
            .font(.app(.subheadline))
            .foregroundStyle(AppColor.secondaryInk)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
