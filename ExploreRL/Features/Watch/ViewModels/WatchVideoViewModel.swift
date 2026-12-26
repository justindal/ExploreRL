import SwiftUI

@Observable
final class WatchVideoViewModel {
    enum State: Equatable {
        case idle
        case making(Double)
        case ready(URL)
        case failed(String)
    }

    private(set) var state = State.idle
    private var task: Task<Void, Never>?

    var isMaking: Bool { progress != nil }

    var progress: Double? {
        if case .making(let progress) = state { progress } else { nil }
    }

    var url: URL? {
        if case .ready(let url) = state { url } else { nil }
    }

    var failure: String? {
        if case .failed(let message) = state { message } else { nil }
    }

    func make(_ exporter: WatchVideoExporter) {
        guard task == nil else { return }
        state = .making(0)
        task = Task {
            do {
                let url = try await exporter.export { state = .making($0) }
                state = .ready(url)
            } catch {
                state = Task.isCancelled ? .idle : .failed(error.localizedDescription)
            }
            task = nil
        }
    }

    func cancel() {
        task?.cancel()
    }

    func dismiss() {
        guard !isMaking else { return }
        state = .idle
    }
}
