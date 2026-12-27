import SwiftUI

struct SheetEmptyState: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(AppColor.brand)
                .frame(width: 64, height: 64)
                .background(AppColor.brand.opacity(0.12), in: .circle)
                .padding(.bottom, 8)
                .accessibilityHidden(true)
            Text(title)
                .font(.app(.title3).bold())
                .foregroundStyle(AppColor.ink)
            Text(message)
                .foregroundStyle(AppColor.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
        .padding(.vertical, 56)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
