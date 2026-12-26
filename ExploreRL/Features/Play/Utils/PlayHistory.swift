import Foundation

struct PlayHistory {
    static let recentLimit = 50

    var directory = URL.applicationSupportDirectory
        .appending(path: "ExploreRL/Plays", directoryHint: .isDirectory)

    func records(for game: PlayGame) -> [PlayRecord] {
        guard let data = try? Data(contentsOf: file(for: game)) else { return [] }
        return (try? JSONDecoder().decode([PlayRecord].self, from: data)) ?? []
    }

    func best(for game: PlayGame, speed: PlaySpeed) -> Int? {
        records(for: game).filter { $0.speed == speed }.map(\.score).max()
    }

    func save(_ record: PlayRecord) throws {
        var records = records(for: record.game)
        records.removeAll { $0.id == record.id }
        records.append(record)
        records.sort { $0.playedAt > $1.playedAt }
        let best = PlaySpeed.allCases.compactMap { speed in
            records.filter { $0.speed == speed }.max { $0.score < $1.score }?.id
        }
        let kept = records.enumerated()
            .filter { $0.offset < Self.recentLimit || best.contains($0.element.id) }
            .map(\.element)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(kept).write(to: file(for: record.game), options: .atomic)
    }

    private func file(for game: PlayGame) -> URL {
        directory.appending(path: "\(game.rawValue).json")
    }
}
