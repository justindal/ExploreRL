import Foundation
import Gymnazo
import MLX
import Testing

@testable import ExploreRL

@Suite(.serialized) @MainActor
struct PlayTests {
    @Test(arguments: PlayGame.allCases)
    func bothLanesStartTheSame(game: PlayGame) async throws {
        let first = try await PlayLane(game: game).reset(seed: .max)
        let second = try await PlayLane(game: game).reset(seed: .max)
        #expect(first.picture == second.picture)
        #expect(first.observation == second.observation)
    }

    @Test
    func flappyBirdPipesMatchWhateverEachPlayerDoes() async throws {
        let lanes = (PlayLane(game: .flappyBird), PlayLane(game: .flappyBird))
        _ = try await lanes.0.reset(seed: 9)
        _ = try await lanes.1.reset(seed: 9)
        for step in 0..<20 {
            let first = try await lanes.0.step(step % 14 == 0 ? 1 : 0)
            let second = try await lanes.1.step(step % 9 == 0 ? 1 : 0)
            guard case .flappyBird(let a) = first.picture, case .flappyBird(let b) = second.picture
            else { return }
            #expect(a.pipes == b.pipes)
        }
    }

    @Test(arguments: 0..<20)
    func drawnFlappyBirdSizesMatchTheGame(seed: UInt64) async throws {
        var generator = SeededGenerator(seed: seed)
        let lane = PlayLane(game: .flappyBird)
        var frame = try await lane.reset(seed: seed)
        for _ in 0..<2_000 where !frame.isOver {
            guard case .flappyBird(let bird) = frame.picture else { return }
            let gap = bird.pipes.filter { $0.x > 0.15 }.min { $0.x < $1.x }?.gapY ?? 0.5
            let aim = gap - 0.05 + Float.random(in: -0.09...0.05, using: &generator)
            frame = try await lane.step(bird.birdY < aim ? 1 : 0)
            guard case .flappyBird(let next) = frame.picture else { return }
            #expect(FlappyBirdGeometry.touchesAnything(next) == frame.isOver)
        }
    }

    @Test
    func snakeTurnsTowardTheSwipe() {
        var steering = SnakeSteering()
        steering.turn(to: .left)
        #expect(steering.nextAction() == 0)
        steering.turn(to: .up)
        steering.turn(to: .left)
        steering.turn(to: .down)
        #expect(steering.nextAction() == 2)
        #expect(steering.heading == .up)
        #expect(steering.nextAction() == 2)
        #expect(steering.heading == .left)
        #expect(steering.nextAction() == 0)
    }

    @Test
    func snakeMovesTheWayItWasSwiped() async throws {
        let lane = PlayLane(game: .snake)
        var steering = SnakeSteering()
        var frame = try await lane.reset(seed: 3)
        for (direction, x, y) in [(PlayDirection.up, 0, 1), (.left, -1, 0), (.down, 0, -1), (.right, 1, 0)] {
            guard case .snake(let before) = frame.picture else { return }
            steering.turn(to: direction)
            frame = try await lane.step(steering.nextAction())
            guard case .snake(let after) = frame.picture else { return }
            #expect(after.body[0] == SnakeCell(x: before.body[0].x + x, y: before.body[0].y + y))
            if direction == .left { frame = try await lane.step(0) }
        }
    }

    @Test
    func slidingTilesFollowTheGame() async throws {
        var generator = SeededGenerator(seed: 4)
        for seed in 0..<5 as Range<UInt64> {
            let lane = PlayLane(game: .twentyFortyEight)
            var state = PlayLaneState(try await lane.reset(seed: seed))
            while !state.isOver {
                let moves = PlayDirection.allCases.filter { state.frame.allows($0.rawValue) }
                let move = try #require(moves.randomElement(using: &generator))
                let kept = Set(state.tiles.tiles.map(\.id))
                state.advance(
                    to: try await lane.step(move.rawValue), action: move.rawValue, at: .now,
                    stepLength: 0)
                guard case .tiles(let board) = state.frame.picture else {
                    Issue.record("Expected a 2048 board")
                    return
                }
                #expect(state.tiles.values == board.tiles)
                #expect(state.tiles.tiles.filter { !kept.contains($0.id) }.count == 1)
            }
            #expect(state.moves.count > 20)
        }
    }

    @Test(arguments: [
        (5, nil, false, nil, PlayResult.Verdict.solo, "New best"),
        (5, 8, false, nil, .solo, "5 pipes"),
        (5, 8, true, 3, .waiting, "Your agent is still going"),
        (5, 8, true, 6, .lost, "Your agent wins"),
        (5, 8, false, 3, .won, "You win"),
        (5, 8, false, 5, .tied, "It's a tie"),
    ] as [(Int, Int?, Bool, Int?, PlayResult.Verdict, String)])
    func resultNamesTheWinner(
        score: Int, best: Int?, isAgentPlaying: Bool, agentScore: Int?,
        verdict: PlayResult.Verdict, title: String
    ) {
        let result = PlayResult(
            game: .flappyBird, score: score, previousBest: best, agentScore: agentScore,
            isAgentPlaying: isAgentPlaying)
        #expect(result.verdict == verdict)
        #expect(result.title == title)
    }

    @Test
    func historyKeepsTheBestGameWhenOldOnesGo() throws {
        let history = temporaryHistory()
        defer { try? FileManager.default.removeItem(at: history.directory) }
        #expect(history.best(for: .snake, speed: .normal) == nil)
        for index in 0..<(PlayHistory.recentLimit + 10) {
            try history.save(
                PlayRecord(
                    id: UUID(), game: .snake, speed: .normal, seed: .max,
                    playedAt: Date(timeIntervalSince1970: Double(index)), score: index == 0 ? 99 : 1,
                    moves: Data([0, 1, 2])))
        }
        let records = history.records(for: .snake)
        #expect(records.count == PlayHistory.recentLimit + 1)
        #expect(records.last?.seed == .max)
        #expect(history.best(for: .snake, speed: .normal) == 99)
        #expect(history.best(for: .snake, speed: .fast) == nil)
        #expect(history.records(for: .flappyBird).isEmpty)
    }

    @Test
    func soloGameEndsAndIsSaved() async throws {
        let history = temporaryHistory()
        defer { try? FileManager.default.removeItem(at: history.directory) }
        let play = PlayViewModel(game: .snake, history: history)
        await play.open(opponents: [], choosing: nil)
        #expect(play.phase == .ready)
        play.choose(.fast)
        play.press(.move(.up))
        #expect(play.phase == .playing)
        try await wait { play.phase == .finished }
        let record = try #require(history.records(for: .snake).first)
        #expect(record.opponent == nil)
        #expect(record.speed == .fast)
        #expect(record.moves.first == 2)
        try await expectReplay(of: record.moves, scores: record.score, game: .snake, seed: record.seed)

        await play.deal()
        #expect(play.phase == .ready)
        #expect(play.player?.moves.isEmpty == true)
    }

    @Test
    func agentThatCannotLoadLeavesYouPlayingAlone() async throws {
        let missing = URL.temporaryDirectory.appending(path: "Missing-\(UUID().uuidString)")
        let play = PlayViewModel(game: .snake, history: temporaryHistory())
        await play.race(session("Snake", .dqn), checkpointDirectory: missing)
        guard case .failed = play.opponentStatus else {
            Issue.record("The agent loaded without a checkpoint")
            return
        }
        #expect(play.agent == nil)
        #expect(play.isReady)
        await play.deal()
        #expect(play.agent == nil)
        play.press(.tap)
        #expect(play.phase == .playing)
        play.close()
    }

    @Test
    func pausingStopsTheGame() async throws {
        let play = PlayViewModel(game: .snake, history: temporaryHistory())
        await play.open(opponents: [], choosing: nil)
        play.press(.tap)
        try await wait { (play.player?.moves.count ?? 0) >= 1 }
        play.setActive(false)
        #expect(play.phase == .paused)
        try await Task.sleep(for: .milliseconds(200))
        let moves = play.player?.moves.count
        try await Task.sleep(for: .milliseconds(400))
        #expect(play.player?.moves.count == moves)
        play.setActive(true)
        #expect(play.phase == .paused)
        play.press(.tap)
        try await wait { play.player?.moves.count ?? 0 > moves ?? 0 }
        play.close()
    }

    @Test(arguments: [
        (PlayGame.flappyBird, AlgorithmType.dqn), (.snake, .dqn), (.twentyFortyEight, .dqn),
        (.twentyFortyEight, .ppo),
    ])
    func agentRacesFromTheSameStart(game: PlayGame, algorithm: AlgorithmType) async throws {
        let training = TrainViewModel()
        training.updateTrainingConfig(for: game.id) {
            $0.algorithm = algorithm
            $0.totalTimesteps = 100_000
            $0.renderDuringTraining = false
            $0.ppo.nSteps = 8
            $0.ppo.batchSize = 4
            $0.ppo.nEpochs = 1
            $0.ppo.netArch = [8]
            $0.dqn.bufferSize = 64
            $0.dqn.batchSize = 4
            $0.dqn.learningStarts = 0
            $0.dqn.netArch = [8]
        }
        await training.loadEnv(id: game.id)
        training.startTraining(for: game.id)
        try await wait { training.trainingState(for: game.id).currentTimestep >= 32 }
        await training.pauseTraining(for: game.id)
        let snapshot = try await training.makeSnapshot(for: game.id)
        defer { SessionStorage.shared.discard(snapshot) }
        #expect(snapshot.session.playGame == game)

        let history = temporaryHistory()
        defer { try? FileManager.default.removeItem(at: history.directory) }
        let play = PlayViewModel(game: game, history: history)
        await play.race(snapshot.session, checkpointDirectory: snapshot.checkpointDirectory)
        #expect(play.opponentStatus == .ready)
        #expect(play.player?.frame.picture == play.agent?.frame.picture)
        play.choose(.fast)

        if game == .twentyFortyEight {
            for turn in 0..<4_000 where play.phase != .finished {
                play.press(.move(PlayDirection.allCases[turn % 4]))
                try await Task.sleep(for: .milliseconds(3))
            }
        } else {
            play.press(.tap)
        }
        try await wait { play.phase == .finished }
        try await wait(seconds: 120) { play.agent?.isOver == true }
        try await wait { play.result?.isAgentPlaying == false }

        let record = try #require(history.records(for: game).first)
        let opponent = try #require(record.opponent)
        #expect(opponent.hasFinished)
        #expect(opponent.sessionID == snapshot.session.id)
        #expect(opponent.score == play.agent?.score)
        try await expectReplay(of: record.moves, scores: record.score, game: game, seed: record.seed)
        try await expectReplay(of: opponent.moves, scores: opponent.score, game: game, seed: record.seed)
        await training.resetTraining(for: game.id)
    }

    @Test
    func homeListsAgentsThenGamesWithoutOne() {
        let empty = HomePlay(sessions: [])
        #expect(!empty.hasAgents)
        #expect(empty.entries.map(\.game) == PlayGame.allCases)
        #expect(empty.note != nil)

        let play = HomePlay(sessions: [
            session("Snake", .dqn), session("CartPole", .dqn), session("Snake", .ppo),
        ])
        #expect(play.entries.map(\.game) == [.snake, .snake, .flappyBird, .twentyFortyEight])
        #expect(play.entries.map(\.action) == ["Race", "Race", "Play", "Play"])
        #expect(play.note == nil)
    }

    @Test
    func agentsThatNoLongerRunAreNotOffered() async {
        var blocked = session("Snake", .dqn)
        blocked.environmentVersion = EnvironmentVersion.current(for: "Snake") + 1
        #expect(!HomePlay(sessions: [blocked]).hasAgents)

        let play = PlayViewModel(game: .snake, history: temporaryHistory())
        await play.open(opponents: [blocked], choosing: blocked.id)
        #expect(play.opponents.isEmpty)
        #expect(play.opponentStatus == .none)
        #expect(play.isReady)
    }

    @Test
    func racingARecentRunPicksThatRun() async throws {
        let fixture = SessionStorageFixture()
        var agent = session("Snake", .dqn)
        agent.results.meanReward = 90
        try fixture.addAgent(agent)
        var runs = [session("Snake", .dqn), session("Snake", .dqn)]
        for index in runs.indices {
            runs[index].origin = .autosaved
            try fixture.addAgent(runs[index])
        }

        for run in runs {
            let opponents = fixture.storage.opponents(including: run.id)
            #expect(Set(opponents.map(\.id)) == [agent.id, run.id])
            let play = PlayViewModel(game: .snake, history: temporaryHistory())
            await play.open(opponents: opponents, choosing: run.id)
            #expect(play.opponent?.id == run.id)
        }
        #expect(fixture.storage.opponents(including: nil).map(\.id) == [agent.id])
        #expect(fixture.storage.opponents(including: agent.id).map(\.id) == [agent.id])
    }

    private func session(_ environmentID: String, _ algorithm: AlgorithmType) -> SavedSession {
        SavedSession(
            id: UUID(), name: environmentID, environmentID: environmentID, algorithmType: algorithm,
            trainingConfig: TrainingConfig(), results: TrainingResults(), envSettings: [:],
            savedAt: .now)
    }

    private func expectReplay(
        of moves: Data, scores score: Int, game: PlayGame, seed: UInt64
    ) async throws {
        let lane = PlayLane(game: game)
        var frame = try await lane.reset(seed: seed)
        for move in moves { frame = try await lane.step(Int(move)) }
        #expect(frame.score == score)
    }

    private func temporaryHistory() -> PlayHistory {
        PlayHistory(directory: .temporaryDirectory.appending(path: "Plays-\(UUID().uuidString)"))
    }

    private func wait(seconds: Double = 30, until condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(seconds))
        while !condition(), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(5))
        }
        #expect(condition())
    }
}
