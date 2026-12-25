import SwiftUI

struct SystemCheckSlowdowns: View {
    let slowdowns: [Slowdown]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SettingsHeading(title: "Slowing you down")
            SettingsRowGroup {
                ForEach(slowdowns) { slowdown in
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        Image(systemName: slowdown.symbol)
                            .foregroundStyle(AppColor.declining)
                            .frame(width: 24)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(slowdown.title)
                                .font(.app(.headline))
                                .foregroundStyle(AppColor.ink)
                            Text(slowdown.fix)
                                .font(.app(.subheadline))
                                .foregroundStyle(AppColor.secondaryInk)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 12)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
