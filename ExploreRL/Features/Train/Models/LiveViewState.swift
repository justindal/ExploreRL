import Synchronization

nonisolated final class LiveViewState: Sendable {
    private struct Values {
        var isOn: Bool
        var speed: Int
    }

    private let values = Mutex(Values(isOn: true, speed: 60))

    var isOn: Bool { values.withLock { $0.isOn } }

    var speed: Int { values.withLock { $0.speed } }

    func update(isOn: Bool, speed: Int) {
        values.withLock { $0 = Values(isOn: isOn, speed: speed) }
    }
}
