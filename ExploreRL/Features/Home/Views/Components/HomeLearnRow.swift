import SwiftUI

struct HomeLearnRow: View {
    let lesson: HomeLesson

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(lesson.item.title)
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Text(lesson.reason)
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

struct HomeLearnList: View {
    let lessons: [HomeLesson]

    var body: some View {
        ForEach(lessons) { lesson in
            NavigationLink(value: lesson.item) { HomeLearnRow(lesson: lesson) }
                .buttonStyle(.plain)
            if lesson != lessons.last { Divider() }
        }
    }
}
