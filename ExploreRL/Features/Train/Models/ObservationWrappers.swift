import Gymnazo

enum ObservationWrappers {
    nonisolated struct Settings: Sendable {
        var frameSkip: Int
        var grayscale: Bool
        var resizeSize: Int?
        var frameStack: Int?
        var zeroPadding: Bool

        var isIdentity: Bool {
            frameSkip == 1 && !grayscale && resizeSize == nil && frameStack == nil
        }
    }

    static func settings(for id: String, values: [String: SettingValue]) -> Settings? {
        let baseName = id.split(separator: "-").first.map(String.init) ?? id
        guard baseName == "CarRacing" || baseName == "CarRacingDiscrete" else { return nil }

        let resize = values["obs_resize"]?.boolValue ?? true
        let size = max(32, min(96, values["obs_size"]?.intValue ?? 84))
        let frameStack = values["obs_frame_stack"]?.boolValue ?? true
        let stackSize = max(1, values["obs_stack_size"]?.intValue ?? 4)
        let paddingValue = values["obs_stack_padding"]?.stringValue ?? "reset"

        return Settings(
            frameSkip: max(1, values["obs_frame_skip"]?.intValue ?? 2),
            grayscale: values["obs_grayscale"]?.boolValue ?? true,
            resizeSize: resize && size != 96 ? size : nil,
            frameStack: frameStack && stackSize > 1 ? stackSize : nil,
            zeroPadding: paddingValue == "zero"
        )
    }

    static func isActive(for id: String, values: [String: SettingValue]) -> Bool {
        guard let settings = settings(for: id, values: values) else { return false }
        return !settings.isIdentity
    }

    nonisolated static func apply(
        to env: sending any Env,
        settings: Settings?
    ) throws -> sending any Env {
        guard let settings else { return env }
        var wrapped = env
        if settings.frameSkip > 1 {
            wrapped = try wrapped.frameSkipped(settings.frameSkip)
        }
        if settings.grayscale {
            wrapped = try wrapped.grayscale(keepDim: false)
        }
        if let size = settings.resizeSize {
            wrapped = try wrapped.resized(to: (size, size))
        }
        if let stackSize = settings.frameStack {
            wrapped = try wrapped.frameStacked(
                stackSize, paddingType: settings.zeroPadding ? .zero : .reset, stackAxis: -1)
        }
        return wrapped
    }
}
