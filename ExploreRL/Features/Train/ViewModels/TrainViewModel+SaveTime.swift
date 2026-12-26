import Foundation

#if os(iOS)
    import UIKit
#endif

extension TrainViewModel {
    var hasUnsavedRuns: Bool {
        autoSaveTiming != nil && (!trainingTasks.isEmpty || !pendingSaves.isEmpty)
    }

    /// Pauses every run and waits until each is saved.
    func saveBeforeQuitting() async {
        pauseAllTraining(message: "Paused when the app closed. Resume to continue.")
        await finishSaving()
    }

    #if os(iOS)
        /// Asks for time in the background until every run is saved.
        func requestSaveTime() {
            guard backgroundSaveTime == nil, !canTrainInBackground,
                hasUnsavedRuns
            else { return }
            let time = BackgroundSaveTime()
            backgroundSaveTime = time
            Task {
                await finishSaving()
                time.end()
                backgroundSaveTime = nil
            }
        }
    #else
        func requestSaveTime() {}
    #endif
}

#if os(iOS)
    final class BackgroundSaveTime {
        private var identifier = UIBackgroundTaskIdentifier.invalid

        init() {
            identifier = UIApplication.shared.beginBackgroundTask(withName: "Save training") {
                [weak self] in self?.end()
            }
        }

        func end() {
            guard identifier != .invalid else { return }
            UIApplication.shared.endBackgroundTask(identifier)
            identifier = .invalid
        }
    }
#endif
