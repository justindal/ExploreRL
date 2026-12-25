import Foundation
import Observation

@Observable
final class TrainingActivity {
    static let shared = TrainingActivity()

    var isTraining = false {
        didSet {
            #if os(macOS)
                if isTraining != oldValue { updateAppNap() }
            #endif
        }
    }

    #if os(macOS)
        @ObservationIgnored private var activity: (any NSObjectProtocol)?
    #endif

    private init() {}

    #if os(macOS)
        private func updateAppNap() {
            if let activity { ProcessInfo.processInfo.endActivity(activity) }
            activity = isTraining
                ? ProcessInfo.processInfo.beginActivity(
                    options: [.userInitiatedAllowingIdleSystemSleep, .latencyCritical],
                    reason: "Training an agent")
                : nil
        }
    #endif
}
