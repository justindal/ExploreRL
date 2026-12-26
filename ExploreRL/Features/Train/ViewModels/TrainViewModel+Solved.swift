import Gymnazo

extension TrainViewModel {
    func isSolved(_ id: String) -> Bool {
        trainingState(for: id).isSolved(goal: env(for: id)?.spec?.rewardThreshold)
    }

    func hasSolution(for id: String) -> Bool {
        isSolved(id) || solvedAgents[id] != nil
    }

    func refreshSavedAgents() async {
        let specs = await Array(Gymnazo.registry().values)
        let sessions = storage.listSessions()
        savedBestRewards = sessions.reduce(into: [:]) { best, session in
            guard let reward = session.results.bestReward else { return }
            best[session.environmentID] = max(best[session.environmentID] ?? reward, reward)
        }
        solvedAgents = sessions.solvedAgents(in: specs)
    }
}
