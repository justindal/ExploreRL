#if os(macOS)
    import AppKit

    /// Holds the app open until every run is saved, for a limited time.
    final class QuitDelegate: NSObject, NSApplicationDelegate {
        private static let trainers = NSHashTable<TrainViewModel>.weakObjects()
        private static let timeLimit = Duration.seconds(20)

        static func saveBeforeQuitting(_ trainer: TrainViewModel) {
            trainers.add(trainer)
        }

        func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
            let trainers = Self.trainers.allObjects.filter(\.hasUnsavedRuns)
            guard !trainers.isEmpty else { return .terminateNow }
            let saving = Task {
                for trainer in trainers { await trainer.saveBeforeQuitting() }
                sender.reply(toApplicationShouldTerminate: true)
            }
            Task {
                try? await Task.sleep(for: Self.timeLimit)
                saving.cancel()
                sender.reply(toApplicationShouldTerminate: true)
            }
            return .terminateLater
        }
    }
#endif
