import Foundation
import Gymnazo

/// Builds the environment that a saved agent was trained in.
enum SessionEnvironment {
    static func make(
        for session: SavedSession, seed: UInt64? = nil
    ) async throws -> sending ConfiguredEnv {
        let envID = session.environmentID
        let settings = session.envSettings
        let options = try Self.options(for: envID, settings: settings)
        let maxSteps = Self.frozenLakeMaxSteps(for: envID, settings: settings)
        let wrappers = ObservationWrappers.settings(for: envID, values: settings)
        var env = try ObservationWrappers.apply(
            to: try await Gymnazo.make(envID, maxEpisodeSteps: maxSteps, options: options),
            settings: wrappers
        )
        env.renderMode = .human
        return ConfiguredEnv(
            base: env,
            resetSeed: seed ?? resetSeed(settings: settings),
            resetOptions: resetOptions(for: envID, settings: settings)
        )
    }

    static func options(
        for envID: String, settings: [String: SettingValue]
    ) throws -> EnvOptions {
        if envID == MetroRunnerSettings.id {
            return ["config": try MetroRunnerSettings.config(from: settings)]
        }
        var options = EnvOptions()

        if envID.hasPrefix("FrozenLake") {
            let defaultSize = envID.contains("8x8") ? 8 : 4
            let size = settings["size"]?.intValue ?? defaultSize
            let isSlippery = settings["is_slippery"]?.boolValue ?? true
            let successRate = settings["success_rate"]?.floatValue ?? Float(1.0 / 3.0)
            let customMap =
                settings["custom_map"]?.stringValue?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let generatedDesc = settings["_generated_desc"]?.stringValue ?? ""

            if !customMap.isEmpty {
                let rows =
                    customMap
                    .components(separatedBy: CharacterSet(charactersIn: ",\n"))
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
                if !rows.isEmpty {
                    options["desc"] = rows
                }
            } else if !generatedDesc.isEmpty {
                let rows = generatedDesc.components(separatedBy: ",").filter { !$0.isEmpty }
                if !rows.isEmpty {
                    options["desc"] = rows
                }
            } else if size == 4 {
                options["map_name"] = "4x4"
            } else if size == 8 {
                options["map_name"] = "8x8"
            }

            options["is_slippery"] = isSlippery
            options["success_rate"] = successRate
        } else {
            let resetKeys: Set<String> = [
                "seed",
                "x_init",
                "y_init",
                "low",
                "high",
                "randomize",
                "obs_grayscale",
                "obs_resize",
                "obs_size",
                "obs_frame_stack",
                "obs_frame_skip",
                "obs_stack_size",
                "obs_replay_stack_compression",
                "obs_stack_padding",
            ]
            for (key, value) in settings {
                if resetKeys.contains(key) { continue }
                switch value {
                case .bool(let b): options[key] = b
                case .float(let f): options[key] = f
                case .string(let s): options[key] = s
                case .int(let i): options[key] = i
                }
            }
        }

        return options
    }

    static func frozenLakeMaxSteps(
        for envID: String, settings: [String: SettingValue]
    ) -> Int? {
        guard envID.hasPrefix("FrozenLake") else { return nil }
        let defaultSize = envID.contains("8x8") ? 8 : 4
        let size = settings["size"]?.intValue ?? defaultSize
        guard size != 4, size != 8 else { return nil }
        return size * 25
    }

    static func resetOptions(
        for envID: String,
        settings: [String: SettingValue]
    ) -> EnvOptions {
        let baseName = envID.split(separator: "-").first.map(String.init) ?? envID
        var options = EnvOptions()

        if baseName == "Pendulum" {
            if let xInit = settings["x_init"]?.floatValue {
                options["x_init"] = xInit
            }
            if let yInit = settings["y_init"]?.floatValue {
                options["y_init"] = yInit
            }
        } else if baseName == "Acrobot" {
            if let low = settings["low"]?.floatValue {
                options["low"] = low
            }
            if let high = settings["high"]?.floatValue {
                options["high"] = high
            }
        } else if baseName == "CarRacing" || baseName == "CarRacingDiscrete" {
            if let randomize = settings["randomize"]?.boolValue {
                options["randomize"] = randomize
            }
        }

        return options
    }

    static func resetSeed(settings: [String: SettingValue]) -> UInt64? {
        let seedValue =
            settings["seed"]?.stringValue?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if seedValue.isEmpty { return nil }
        return UInt64(seedValue)
    }
}
