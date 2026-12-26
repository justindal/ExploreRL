import Foundation
import Gymnazo

@Observable
final class PlayViewModel {
    enum Phase: Equatable {
        case loading
        case ready
        case playing
        case paused
        case finished
    }

    enum OpponentStatus: Equatable {
        case none
        case loading
        case ready
        case failed(String)
    }

    let game: PlayGame
    private(set) var phase = Phase.loading
    private(set) var player: PlayLaneState?
    private(set) var agent: PlayLaneState?
    private(set) var opponents: [SavedSession] = []
    private(set) var opponent: SavedSession?
    private(set) var opponentStatus = OpponentStatus.none
    private(set) var speed = PlaySpeed.normal
    private(set) var best: Int?
    private(set) var blockedMoves = 0
    private(set) var failure: String?
    private(set) var seed: UInt64 = 0

    private let history: PlayHistory
    private var round = 0
    private var previousBest: Int?
    private var playerLane: PlayLane
    private var agentLane: PlayLane
    private var policy: PlayAgent?
    private var record: PlayRecord?
    private var isActive = true

    private var taps = 0
    private var steering = SnakeSteering()
    private var slides: [PlayDirection] = []
    private var owedAgentMoves = 0
    private var playerTask: Task<Void, Never>?
    private var agentTask: Task<Void, Never>?

    init(game: PlayGame, history: PlayHistory = PlayHistory()) {
        self.game = game
        self.history = history
        playerLane = PlayLane(game: game)
        agentLane = PlayLane(game: game)
    }

    var result: PlayResult? {
        guard phase == .finished, let player else { return nil }
        return PlayResult(
            game: game, score: player.score, previousBest: previousBest, agentScore: agent?.score,
            isAgentPlaying: agent.map { !$0.isOver } ?? false)
    }

    var agentDetail: String {
        guard let agent, let player else { return "" }
        if opponentStatus == .loading { return "Getting ready" }
        if phase == .ready { return "Same start as you" }
        if agent.score == player.score {
            if !agent.isOver { return "Neck and neck" }
            return player.isOver ? "Tied with you" : "One more beats it"
        }
        let gap = abs(agent.score - player.score).formatted()
        return agent.score > player.score ? "\(gap) ahead of you" : "\(gap) behind you"
    }

    private var hasRacer: Bool { opponentStatus == .loading || opponentStatus == .ready }

    var isReady: Bool { phase == .ready && opponentStatus != .loading }

    // MARK: Setup

    func open(opponents sessions: [SavedSession], choosing id: UUID?) async {
        opponents = sessions
            .filter { $0.playGame == game && SessionCompatibility.issue(with: $0) == nil }
            .sorted {
                ($0.results.meanReward ?? -.infinity) > ($1.results.meanReward ?? -.infinity)
            }
        opponent = opponents.first { $0.id == id } ?? opponents.first
        opponentStatus = opponent == nil ? .none : .loading
        await deal()
        await loadOpponent()
    }

    func choose(_ session: SavedSession?) async {
        guard phase == .ready, session != opponent else { return }
        opponent = session
        policy = nil
        opponentStatus = session == nil ? .none : .loading
        await deal()
        await loadOpponent()
    }

    func choose(_ speed: PlaySpeed) {
        guard phase == .ready else { return }
        self.speed = speed
        best = history.best(for: game, speed: speed)
        previousBest = best
    }

    func deal(seed: UInt64 = .random(in: .min ... .max)) async {
        stopTasks()
        updateRecord()
        round += 1
        let round = round
        let lanes = (PlayLane(game: game), PlayLane(game: game))
        do {
            let first = try await lanes.0.reset(seed: seed)
            let agentFirst = try await lanes.1.reset(seed: seed)
            guard round == self.round else { return }
            (playerLane, agentLane) = lanes
            self.seed = seed
            player = PlayLaneState(first)
            agent = hasRacer ? PlayLaneState(agentFirst) : nil
            taps = 0
            steering = SnakeSteering()
            slides = []
            owedAgentMoves = 0
            record = nil
            best = history.best(for: game, speed: speed)
            previousBest = best
            phase = .ready
        } catch {
            failure = error.localizedDescription
        }
    }

    private func loadOpponent(from directory: URL? = nil) async {
        guard let session = opponent else { return }
        do {
            let policy = try await PlayAgent.load(session, checkpointDirectory: directory)
            if let frame = agent?.frame { _ = try await policy.action(for: frame) }
            guard opponent?.id == session.id else { return }
            self.policy = policy
            opponentStatus = .ready
        } catch {
            guard opponent?.id == session.id else { return }
            dropAgent(SessionCompatibility.explain(error, loading: session))
        }
    }

    func race(_ session: SavedSession, checkpointDirectory: URL) async {
        opponent = session
        opponentStatus = .loading
        await deal()
        await loadOpponent(from: checkpointDirectory)
    }

    func dismissFailure() {
        failure = nil
    }

    private func dropAgent(_ error: any Error) {
        opponentStatus = .failed(error.localizedDescription)
        policy = nil
        agent = nil
    }

    // MARK: Playing

    func press(_ input: PlayInput) {
        switch phase {
        case .ready where opponentStatus != .loading:
            guard accepts(input) else { return }
            phase = .playing
            take(input)
            startTasks()
        case .paused:
            guard accepts(input) else { return }
            resume()
            take(input)
        case .playing:
            take(input)
        case .loading, .ready, .finished:
            break
        }
    }

    private func accepts(_ input: PlayInput) -> Bool {
        game != .twentyFortyEight || input != .tap || phase == .paused
    }

    private func take(_ input: PlayInput) {
        switch (game, input) {
        case (.flappyBird, .tap), (.flappyBird, .move(.up)):
            taps += 1
        case (.snake, .move(let direction)):
            steering.turn(to: direction)
        case (.twentyFortyEight, .move(let direction)):
            guard slides.count < 3 else { return }
            slides.append(direction)
            startPlayer()
        default:
            break
        }
    }

    func pause() {
        guard phase == .playing else { return }
        phase = .paused
        stopTasks()
    }

    func resume() {
        guard phase == .paused, isActive else { return }
        phase = .playing
        startTasks()
    }

    func setActive(_ active: Bool) {
        isActive = active
        if active {
            if phase == .finished { startAgent() }
        } else {
            pause()
            stopTasks()
        }
    }

    func close() {
        stopTasks()
        updateRecord()
    }

    private func startTasks() {
        startPlayer()
        startAgent()
    }

    private func stopTasks() {
        playerTask?.cancel()
        agentTask?.cancel()
    }

    // MARK: Your lane

    private func startPlayer() {
        guard phase == .playing, playerTask?.isCancelled ?? true else { return }
        let (previous, round) = (playerTask, round)
        playerTask = Task { [weak self] in
            await previous?.value
            await self?.runPlayer(round: round)
        }
    }

    private func runPlayer(round: Int) async {
        defer { if !Task.isCancelled, round == self.round { playerTask = nil } }
        var clock = StepClock()
        let stepLength = 1 / game.stepsPerSecond(at: speed)
        while !Task.isCancelled, phase == .playing, round == self.round {
            do {
                var date = Date.now
                if game.usesTimer { date = try await clock.waitForNextStep(every: stepLength) }
                guard let action = nextAction() else { return }
                let frame = try await playerLane.step(action)
                guard round == self.round else { return }
                player?.advance(to: frame, action: action, at: date, stepLength: stepLength)
                if !game.usesTimer {
                    owedAgentMoves += 1
                    startAgent()
                }
                if player?.isOver == true { finish() }
            } catch is CancellationError {
                return
            } catch {
                failure = error.localizedDescription
                return
            }
        }
    }

    private func nextAction() -> Int? {
        switch game {
        case .flappyBird:
            guard taps > 0 else { return 0 }
            taps = 0
            return 1
        case .snake:
            return steering.nextAction()
        case .twentyFortyEight:
            while !slides.isEmpty {
                let direction = slides.removeFirst()
                if player?.frame.allows(direction.rawValue) == true { return direction.rawValue }
                blockedMoves += 1
            }
            return nil
        }
    }

    private func finish() {
        phase = .finished
        guard let player else { return }
        best = max(best ?? 0, player.score)
        record = PlayRecord(
            id: UUID(), game: game, speed: speed, seed: seed, playedAt: .now, score: player.score,
            moves: Data(player.moves), opponent: recordedOpponent)
        saveRecord()
        startAgent()
    }

    // MARK: Agent's lane

    private func startAgent() {
        guard isActive, policy != nil, agent?.isOver == false,
            phase == .playing || phase == .finished, agentTask?.isCancelled ?? true
        else { return }
        let (previous, round) = (agentTask, round)
        agentTask = Task { [weak self] in
            await previous?.value
            await self?.runAgent(round: round)
        }
    }

    private func runAgent(round: Int) async {
        defer { if !Task.isCancelled, round == self.round { agentTask = nil } }
        var clock = StepClock()
        let normalLength = 1 / game.stepsPerSecond(at: speed)
        while !Task.isCancelled, round == self.round, let policy, let frame = agent?.frame,
            agent?.isOver == false
        {
            do {
                let stepLength = phase == .finished && game.usesTimer ? normalLength / 4 : normalLength
                var date = Date.now
                if game.usesTimer || phase == .finished {
                    date = try await clock.waitForNextStep(every: stepLength)
                } else if owedAgentMoves > 0 {
                    owedAgentMoves -= 1
                } else {
                    return
                }
                let action = try await policy.action(for: frame)
                let next = try await agentLane.step(action)
                guard round == self.round else { return }
                agent?.advance(to: next, action: action, at: date, stepLength: stepLength)
                agent?.applyAgentLimits(for: game)
                if agent?.isOver == true, phase == .finished { updateRecord() }
            } catch is CancellationError {
                return
            } catch {
                guard round == self.round else { return }
                dropAgent(error)
                return
            }
        }
    }

    // MARK: History

    private var recordedOpponent: PlayRecord.Opponent? {
        guard let opponent, let agent else { return nil }
        return PlayRecord.Opponent(
            sessionID: opponent.id, name: opponent.name, score: agent.score,
            moves: Data(agent.moves), hasFinished: agent.isOver)
    }

    private func updateRecord() {
        guard let record, record.opponent?.hasFinished == false else { return }
        self.record?.opponent = recordedOpponent
        saveRecord()
    }

    private func saveRecord() {
        guard let record else { return }
        do {
            try history.save(record)
        } catch {
            failure = "This game couldn't be saved. \(error.localizedDescription)"
        }
    }
}
