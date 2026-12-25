import Foundation

#if os(iOS)
    extension TrainViewModel {
        var canTrainInBackground: Bool {
            guard #available(iOS 26.0, *) else { return false }
            return backgroundTask?.isRunning == true
        }

        func beginBackgroundTask(for id: String) {
            guard #available(iOS 26.0, *), isTrainingActive else { return }
            let task = backgroundTask ?? BackgroundTrainingTask { [weak self] in
                self?.backgroundTaskDidExpire()
            }
            backgroundTask = task
            task.start(title: "Training \(runName(for: id))", subtitle: "Starting…")
        }

        func updateBackgroundTask() {
            guard #available(iOS 26.0, *), let backgroundTask else { return }
            let ids = trainingTasks.keys.sorted()
            guard let first = ids.first else {
                backgroundTask.finish(success: true)
                return
            }
            backgroundTask.update(
                title: ids.count == 1 ? "Training \(runName(for: first))" : "Training \(ids.count) agents",
                subtitle: ids.count == 1 ? runDetail(for: first) : "ExploreRL",
                completed: ids.reduce(0) { $0 + trainingState(for: $1).currentTimestep },
                total: ids.reduce(0) { $0 + trainingConfig(for: $1).totalTimesteps }
            )
        }

        private func backgroundTaskDidExpire() {
            guard !isTrainingActive else { return }
            pauseAllTraining(message: "Paused because background time ended. Resume to continue.")
        }

        @available(iOS 26.0, *)
        private var backgroundTask: BackgroundTrainingTask? {
            get { backgroundTaskStorage as? BackgroundTrainingTask }
            set { backgroundTaskStorage = newValue }
        }
    }
#else
    extension TrainViewModel {
        var canTrainInBackground: Bool { false }
        func beginBackgroundTask(for id: String) {}
        func updateBackgroundTask() {}
    }
#endif
