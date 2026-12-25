import SwiftUI

struct SessionFactList: View {
    let facts: [SessionFact]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(facts) { fact in
                LabeledContent {
                    Text(fact.value)
                        .fontWeight(.medium)
                        .foregroundStyle(AppColor.ink)
                        .monospacedDigit()
                } label: {
                    Text(fact.title)
                        .foregroundStyle(AppColor.secondaryInk)
                }
                .font(.app(.subheadline))
                .padding(.vertical, 12)
                if fact.id != facts.last?.id { Divider() }
            }
        }
    }
}
