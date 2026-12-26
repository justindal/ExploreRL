import Gymnazo
import MLX
import Testing

@testable import ExploreRL

@Suite(.serialized)
struct PuzzleEnvironmentTests {
    @Test(arguments: [("FallingBlocks", 26, 24), ("Minesweeper", 50, 25)]) @MainActor
    func puzzlesLoadWithDefaultsAndReportAllowedMoves(
        id: String, observationCount: Int, actionCount: Int
    ) async throws {
        let training = TrainViewModel()
        await training.loadEnv(id: id)
        let env = try #require(training.env(for: id))
        #expect(training.availableAlgorithms(for: id, env: env) == [.dqn, .ppo])
        #expect(env.observationSpace.shape == [observationCount])
        #expect((env.actionSpace as? Discrete)?.n == actionCount)
        #expect(EnvironmentPoster(environmentID: id) != .generic)

        var algorithmEnv = try await training.makeAlgorithmEnv(for: id)
        let reset = try algorithmEnv.reset(seed: 1, options: nil)
        let mask = try #require(reset.actionMask)
        #expect(mask.count == actionCount)
        let action = try #require(mask.firstIndex(of: true))
        #expect(try algorithmEnv.step(MLXArray(Int32(action))).actionMask?.count == actionCount)
    }

    @Test @MainActor
    func puzzleSettingsChangeTheBoard() async throws {
        let training = TrainViewModel()
        training.updateSetting(for: "FallingBlocks", key: "width", value: .int(10))
        training.updateSetting(for: "FallingBlocks", key: "height", value: .int(20))
        training.updateSetting(for: "FallingBlocks", key: "observes_board", value: .bool(true))
        await training.loadEnv(id: "FallingBlocks")
        let blocks = try #require(training.env(for: "FallingBlocks"))
        #expect(blocks.observationSpace.shape == [214])
        #expect((blocks.actionSpace as? Discrete)?.n == 40)
        guard case .other(let blocksPicture) = try blocks.render() else {
            Issue.record("Falling Blocks returned no picture")
            return
        }
        #expect((blocksPicture as? FallingBlocksSnapshot)?.width == 10)

        for key in ["width", "height"] {
            training.updateSetting(for: "Minesweeper", key: key, value: .int(9))
        }
        training.updateSetting(for: "Minesweeper", key: "mines", value: .int(10))
        await training.loadEnv(id: "Minesweeper")
        let mines = try #require(training.env(for: "Minesweeper"))
        #expect((mines.actionSpace as? Discrete)?.n == 81)
        guard case .other(let minesPicture) = try mines.render() else {
            Issue.record("Minesweeper returned no picture")
            return
        }
        #expect((minesPicture as? MinesweeperSnapshot)?.mineCount == 10)
    }

    @Test @MainActor
    func everyMineCountFitsTheSmallestBoard() async throws {
        let definitions = EnvSettingsConfig.settings(for: "Minesweeper")
        let training = TrainViewModel()
        for (key, bound) in [
            ("width", \ClosedRange<Float>.lowerBound), ("height", \.lowerBound),
            ("mines", \.upperBound),
        ] {
            let range = try #require(definitions.first { $0.id == key }?.range)
            training.updateSetting(
                for: "Minesweeper", key: key, value: .int(Int(range[keyPath: bound])))
        }
        await training.loadEnv(id: "Minesweeper")
        #expect(training.env(for: "Minesweeper") != nil)
    }

    @Test(arguments: [AlgorithmType.dqn, .ppo]) @MainActor
    func minesweeperEvaluationNeverRepeatsACell(algorithm: AlgorithmType) async throws {
        let id = "Minesweeper"
        let training = TrainViewModel()
        training.updateTrainingConfig(for: id) {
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
        await training.loadEnv(id: id)
        training.startTraining(for: id)
        let deadline = ContinuousClock.now.advanced(by: .seconds(20))
        while training.trainingState(for: id).status == .training,
            training.trainingState(for: id).currentTimestep < 32, ContinuousClock.now < deadline
        {
            try await Task.sleep(for: .milliseconds(10))
        }
        await training.pauseTraining(for: id)
        #expect(training.trainingState(for: id).currentTimestep >= 32)
        let snapshot = try await training.makeSnapshot(for: id)
        defer { SessionStorage.shared.discard(snapshot) }

        for renderEnabled in [false, true] {
            let evaluation = EvaluateViewModel()
            await evaluation.loadSession(
                snapshot.session, checkpointDirectory: snapshot.checkpointDirectory)
            evaluation.state.totalEpisodes = 10
            evaluation.state.renderFPS = 0
            evaluation.state.renderEnabled = renderEnabled
            evaluation.startEvaluation()
            let deadline = ContinuousClock.now.advanced(by: .seconds(20))
            while evaluation.state.status == .running, ContinuousClock.now < deadline {
                try await Task.sleep(for: .milliseconds(10))
            }
            #expect(evaluation.state.status == .completed)
            #expect(evaluation.state.episodeLengths.count == 10)
            #expect(evaluation.state.episodeLengths.allSatisfy { $0 <= 22 })
            if renderEnabled { #expect(evaluation.renderSnapshot is MinesweeperSnapshot) }
            await evaluation.finishEvaluation()
        }
        await training.resetTraining(for: id)
    }
}
