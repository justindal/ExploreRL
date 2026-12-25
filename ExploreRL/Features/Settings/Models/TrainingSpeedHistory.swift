import Foundation

struct TrainingSpeedHistory: Codable, Equatable {
    private(set) var latest: TrainingSpeed?
    private(set) var previous: TrainingSpeed?

    var comparison: SpeedComparison? {
        guard let latest, let previous else { return nil }
        return SpeedComparison(current: latest, previous: previous)
    }

    mutating func record(_ speed: TrainingSpeed) {
        previous = latest
        latest = speed
    }

    static func load(from defaults: UserDefaults = .standard) -> TrainingSpeedHistory {
        guard let data = defaults.data(forKey: AppPreferenceKeys.trainingSpeedHistory),
            let history = try? JSONDecoder().decode(TrainingSpeedHistory.self, from: data)
        else { return TrainingSpeedHistory() }
        return history
    }

    func save(to defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(self) else { return }
        defaults.set(data, forKey: AppPreferenceKeys.trainingSpeedHistory)
    }
}
