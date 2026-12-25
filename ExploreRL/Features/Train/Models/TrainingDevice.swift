import MLX

enum TrainingDevice {
    case gpu
    case cpu

    private var device: Device {
        switch self {
        case .gpu: .gpu
        case .cpu: .cpu
        }
    }

    func run(_ work: @escaping @MainActor @Sendable () async throws -> Void) async throws {
        MLX.compile(enable: self == .gpu)
        setCoreDefault()
        defer {
            if self == .gpu { Stream.gpu.synchronize() }
        }
        try await Device.withDefaultDevice(device, work)
    }

    static func prepare(_ work: @escaping @MainActor @Sendable () async throws -> Void) async throws {
        try await Device.withDefaultDevice(.cpu, work)
    }

    @diagnose(
        DeprecatedDeclaration, as: ignored,
        reason: "withDefaultDevice() leaves MLX's core default on the GPU, so gradients still run there."
    )
    private func setCoreDefault() {
        Device.setDefault(device: device)
    }
}
