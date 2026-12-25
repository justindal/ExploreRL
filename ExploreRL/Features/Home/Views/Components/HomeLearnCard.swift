import SwiftUI

struct HomeLearnCard: View {
    let item: ExploreItem

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.app(.headline))
                Text(item.subtitle)
                    .font(.app(.footnote).weight(.medium))
                    .opacity(0.8)
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(Color(hex: 0x2A2158))
            .frame(maxWidth: .infinity, alignment: .leading)
            LearningLoopArt()
                .frame(width: 92, height: 92)
        }
        .padding(.leading, 22)
        .padding(.trailing, 18)
        .padding(.vertical, 12)
        .background(Color(hex: 0xDED6FB), in: .rect(cornerRadius: 26, style: .continuous))
        .contentShape(.rect(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct HomeLearnRow: View {
    let item: ExploreItem

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Text(item.subtitle)
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right")
                .font(.app(.footnote).weight(.semibold))
                .foregroundStyle(AppColor.secondaryInk)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
