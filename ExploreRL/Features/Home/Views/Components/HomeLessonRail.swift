import SwiftUI

struct HomeLessonRail: View {
    let lessons: [HomeLesson]
    let margin: CGFloat

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 12) {
                ForEach(Array(lessons.enumerated()), id: \.element.id) { index, lesson in
                    NavigationLink(value: lesson.item) {
                        HomeLessonCard(lesson: lesson, index: index)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .contentMargins(.horizontal, margin, for: .scrollContent)
        .scrollIndicators(.hidden)
    }
}
