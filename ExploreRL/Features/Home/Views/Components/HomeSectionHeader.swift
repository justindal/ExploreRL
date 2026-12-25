import SwiftUI

struct HomeSectionHeader<Trailing: View>: View {
    let title: String
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.app(.title3).bold())
                .foregroundStyle(AppColor.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 12)
            trailing
                .font(.app(.subheadline).weight(.medium))
                .foregroundStyle(AppColor.brand)
                .buttonStyle(.plain)
        }
        .padding(.horizontal, 4)
    }
}

extension HomeSectionHeader where Trailing == EmptyView {
    init(title: String) {
        self.init(title: title) { EmptyView() }
    }
}
