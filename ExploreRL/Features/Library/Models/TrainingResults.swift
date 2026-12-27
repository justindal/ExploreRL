import Foundation

nonisolated struct TrainingResults: Equatable, Codable, Sendable {
    var status: TrainingStatus = .idle
    var statusMessage: String?
    var currentTimestep = 0
    var episodeCount = 0
    var meanReward: Double?
    var meanEpisodeLength: Double?
    var explorationRate: Double?
    var bestReward: Double?
    var rewardPreview: [RewardCurve.Point] = []
    var renderVersion = 0
    var earlyStop: EarlyStop?
}

nonisolated extension TrainingState {
    init(results: TrainingResults, history: TrainingHistory = TrainingHistory()) {
        self.init()
        status = results.status
        statusMessage = results.statusMessage
        currentTimestep = results.currentTimestep
        episodeCount = results.episodeCount
        meanReward = results.meanReward
        meanEpisodeLength = results.meanEpisodeLength
        explorationRate = results.explorationRate
        renderVersion = results.renderVersion
        earlyStop = results.earlyStop
        self.history = history
    }

    var results: TrainingResults {
        TrainingResults(
            status: status,
            statusMessage: statusMessage,
            currentTimestep: currentTimestep,
            episodeCount: episodeCount,
            meanReward: meanReward.flatMap { $0.isFinite ? $0 : nil },
            meanEpisodeLength: meanEpisodeLength.flatMap { $0.isFinite ? $0 : nil },
            explorationRate: explorationRate.flatMap { $0.isFinite ? $0 : nil },
            bestReward: history[.reward].values.max(),
            rewardPreview: RewardCurve(
                steps: history[.reward].steps, rewards: history[.reward].values, maximumPoints: 60
            ).average,
            renderVersion: renderVersion,
            earlyStop: earlyStop
        )
    }
}
