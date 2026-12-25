import Foundation

#if os(iOS)
    import BackgroundTasks

    @available(iOS 26.0, *)
    final class BackgroundTrainingTask {
        private static let identifierPrefix = "com.justindaludado.ExploreRL.training"

        private(set) var isRunning = false
        private var identifier: String?
        private var task: BGContinuedProcessingTask?
        private let onExpiration: () -> Void

        init(onExpiration: @escaping () -> Void) {
            self.onExpiration = onExpiration
        }

        func start(title: String, subtitle: String) {
            guard identifier == nil else { return }
            let identifier = "\(Self.identifierPrefix).\(UUID().uuidString)"
            let isRegistered = BGTaskScheduler.shared.register(
                forTaskWithIdentifier: identifier, using: .main
            ) { [weak self] task in
                self?.launch(task, identifier: identifier)
            }
            guard isRegistered else { return }

            let request = BGContinuedProcessingTaskRequest(
                identifier: identifier, title: title, subtitle: subtitle
            )
            request.strategy = .fail
            do {
                try BGTaskScheduler.shared.submit(request)
                self.identifier = identifier
            } catch {
                self.identifier = nil
            }
        }

        func update(title: String, subtitle: String, completed: Int, total: Int) {
            guard let task else { return }
            task.progress.totalUnitCount = Int64(max(1, total))
            task.progress.completedUnitCount = Int64(min(completed, total))
            if task.title != title || task.subtitle != subtitle {
                task.updateTitle(title, subtitle: subtitle)
            }
        }

        func finish(success: Bool) {
            if let task {
                task.setTaskCompleted(success: success)
            } else if let identifier {
                BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: identifier)
            }
            task = nil
            identifier = nil
            isRunning = false
        }

        private func launch(_ launched: BGTask, identifier: String) {
            guard identifier == self.identifier, let launched = launched as? BGContinuedProcessingTask else {
                launched.setTaskCompleted(success: false)
                return
            }
            task = launched
            isRunning = true
            launched.expirationHandler = { @Sendable [weak self] in
                Task { @MainActor in
                    guard let self, self.identifier == identifier else { return }
                    self.onExpiration()
                    self.finish(success: false)
                }
            }
        }
    }
#endif
