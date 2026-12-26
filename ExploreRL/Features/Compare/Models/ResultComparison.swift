import Foundation

struct ResultComparison: Equatable {
    let rows: [ComparisonRow]

    init(_ agents: AgentPair<SavedSession>) {
        rows = [
            ComparisonRow(
                title: "Final reward",
                values: agents.map { Self.reward($0.results.meanReward, in: $0) }),
            ComparisonRow(
                title: "Best reward",
                values: agents.map { Self.reward($0.results.bestReward, in: $0) }),
            ComparisonRow(
                title: "Steps",
                values: agents.map {
                    ComparisonValue(text: $0.results.currentTimestep.formatted())
                }),
            ComparisonRow(title: "Training time", values: agents.map(Self.trainingTime)),
        ]
    }

    private static func reward(_ value: Double?, in agent: SavedSession) -> ComparisonValue {
        guard agent.results.episodeCount > 0 else { return .missing("No episodes") }
        guard let value, value.isFinite else { return .missing("Not recorded") }
        return ComparisonValue(text: value.rewardText)
    }

    private static func trainingTime(_ agent: SavedSession) -> ComparisonValue {
        guard let seconds = agent.activeTrainingSeconds, seconds.isFinite, seconds > 0 else {
            return .missing("Not recorded")
        }
        let isPartial = (agent.timingStartTimestep ?? 0) > 0
        let time = Duration.seconds(seconds.rounded()).formatted(
            .units(allowed: [.hours, .minutes, .seconds], width: .narrow, maximumUnitCount: 2))
        return ComparisonValue(text: isPartial ? "Over \(time)" : time)
    }
}
