import Charts
import SwiftUI

struct HomeWeekCard: View {
    let week: HomeWeek

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(week.duration)
                    .font(.app(.largeTitle).bold())
                    .foregroundStyle(AppColor.ink)
                Text("\(week.steps.formatted(.number.notation(.compactName))) steps, \(week.episodes.formatted()) episodes")
                    .font(.app(.subheadline).weight(.medium))
                    .foregroundStyle(AppColor.secondaryInk)
            }
            .monospacedDigit()
            Chart(week.days) { day in
                BarMark(
                    x: .value("Day", day.date, unit: .day),
                    y: .value("Minutes", max(day.minutes, 1.2)), width: .ratio(0.62)
                )
                .clipShape(.rect(cornerRadius: 7, style: .continuous))
                .foregroundStyle(
                    Calendar.current.isDateInToday(day.date)
                        ? AppColor.brand : AppColor.brand.opacity(0.35))
            }
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                        .font(.app(.caption).weight(.medium))
                        .foregroundStyle(AppColor.secondaryInk)
                }
            }
            .frame(height: 112)
        }
        .surfacePanel(padding: 18)
        .accessibilityElement(children: .combine)
    }
}
