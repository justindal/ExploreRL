import Foundation

struct HomeWeek: Equatable {
    struct Day: Identifiable, Equatable {
        let date: Date
        let minutes: Double

        var id: Date { date }
    }

    let days: [Day]
    let steps: Int
    let episodes: Int

    var duration: String {
        Duration.seconds(days.reduce(0) { $0 + $1.minutes } * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }
}
