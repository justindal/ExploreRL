import Foundation
import Testing

@testable import ExploreRL

struct TrainingHistoryTests {
    @Test func testBinary_restoresEverySeriesExactly() throws {
        var history = TrainingHistory()
        for (index, metric) in TrainingHistory.Metric.allCases.enumerated() {
            let count = index * 500 + 1
            history[metric] = .init(
                steps: (0..<count).map { $0 * 1_000_003 },
                values: (0..<count).map { sin(Double($0)) / 3 })
        }
        #expect(try TrainingHistory(data: history.encoded()) == history)
        #expect(try TrainingHistory(data: TrainingHistory().encoded()).isEmpty)
    }

    @Test func testBinary_whenDamaged_throwsInsteadOfCrashing() throws {
        let data = try SessionStorageFixture.state.history.encoded()
        for length in stride(from: 0, to: data.count, by: 97) {
            #expect(throws: SessionReadError.damagedCharts) {
                try TrainingHistory(data: data.prefix(length))
            }
        }
        var newer = data
        newer[4] = 9
        #expect(throws: SessionReadError.newerVersion) { try TrainingHistory(data: newer) }
    }

    @Test func testSeries_dropsValuesThatAreNotNumbers() {
        let series = TrainingHistory.Series(steps: [1, 2, 3], values: [1, .nan, 3])
        #expect(series.steps == [1, 3] && series.values == [1, 3])
    }

    @Test func testGymnazoRelease_matchesTheResolvedPackage() throws {
        let resolved = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "ExploreRL.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved")
        guard let contents = try? String(contentsOf: resolved, encoding: .utf8) else { return }
        #expect(contents.contains(GymnazoRelease.revision))
    }
}
