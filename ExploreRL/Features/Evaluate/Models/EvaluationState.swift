//
//  EvaluationState.swift
//  ExploreRL
//

import Foundation

enum EvaluationStatus: Equatable {
    case idle
    case loading
    case running
    case completed
    case failed(String)

    var errorMessage: String? {
        if case .failed(let message) = self { message } else { nil }
    }
}

struct EvaluationEpisode: Identifiable, Equatable {
    let number: Int
    let reward: Double
    let length: Int

    var id: Int { number }
}

struct EvaluationState {
    var status: EvaluationStatus = .idle
    var currentEpisode: Int = 0
    var totalEpisodes: Int = 10
    var episodeRewards: [Double] = []
    var episodeLengths: [Int] = []
    var currentStep: Int = 0
    var renderEnabled: Bool = true
    var renderFPS: Int = 60
    var renderVersion: Int = 0

    var episodes: [EvaluationEpisode] {
        zip(episodeRewards, episodeLengths).enumerated().map { index, episode in
            EvaluationEpisode(number: index + 1, reward: episode.0, length: episode.1)
        }
    }

    /// The best episode, unless others did just as well.
    var bestEpisode: EvaluationEpisode? {
        guard episodeRewards.count > 1, let best = episodeRewards.max() else { return nil }
        let leaders = episodes.filter { $0.reward == best }
        return leaders.count == 1 ? leaders.first : nil
    }

    var showsResults: Bool { status == .running || !episodeRewards.isEmpty }

    var averageTitle: String {
        switch status {
        case .running: "Average so far"
        case .completed: "Average reward"
        case .idle, .loading, .failed:
            episodeRewards.count == 1
                ? "Reward of 1 episode" : "Average of \(episodeRewards.count) episodes"
        }
    }

    var meanReward: Double? {
        guard !episodeRewards.isEmpty else { return nil }
        return episodeRewards.reduce(0, +) / Double(episodeRewards.count)
    }

    var stdReward: Double? {
        guard episodeRewards.count > 1, let mean = meanReward else { return nil }
        let variance =
            episodeRewards.reduce(0) { $0 + ($1 - mean) * ($1 - mean) }
            / Double(episodeRewards.count)
        return variance.squareRoot()
    }

    var meanLength: Double? {
        guard !episodeLengths.isEmpty else { return nil }
        return Double(episodeLengths.reduce(0, +)) / Double(episodeLengths.count)
    }

    var progress: Double {
        switch status {
        case .running: Double(currentEpisode) / Double(max(1, totalEpisodes))
        case .completed: 1
        case .idle, .loading, .failed: 0
        }
    }

    mutating func reset() {
        status = .idle
        currentEpisode = 0
        currentStep = 0
        episodeRewards = []
        episodeLengths = []
        renderVersion = 0
    }

    mutating func recordStep() {
        currentStep += 1
    }

    mutating func recordEpisode(reward: Double, length: Int) {
        episodeRewards.append(reward)
        episodeLengths.append(length)
        currentEpisode = episodeRewards.count
        currentStep = 0
    }
}
