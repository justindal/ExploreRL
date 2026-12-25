import SwiftUI

struct FactView: View {
    let title: String
    let value: String

    init(_ title: String, _ value: String) {
        self.title = title
        self.value = value
    }

    init(_ title: String, _ value: Double?, digits: Int) {
        self.init(title, value?.formatted(.number.precision(.fractionLength(digits))) ?? "—")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.app(.footnote))
                .foregroundStyle(AppColor.secondaryInk)
            Text(value)
                .font(.app(.title3).weight(.semibold))
                .foregroundStyle(AppColor.ink)
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct FactGrid<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.flexible(), alignment: .leading),
                count: dynamicTypeSize.isAccessibilitySize ? 1 : 3),
            alignment: .leading, spacing: 18
        ) {
            content
        }
    }
}
