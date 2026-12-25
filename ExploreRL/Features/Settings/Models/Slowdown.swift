import Foundation

struct Slowdown: Identifiable, Equatable {
    let title: String
    let fix: String
    let symbol: String

    var id: String { title }

    static func current(info: DeviceInfo, device: DeviceKind) -> [Slowdown] {
        var slowdowns: [Slowdown] = []
        if info.lowPowerMode {
            slowdowns.append(
                Slowdown(
                    title: "Low Power Mode is on",
                    fix: "It slows training down. Turn it off in \(device == .mac ? "System Settings" : "Settings"), under Battery.",
                    symbol: "battery.25percent"))
        }
        switch info.thermalState {
        case "Fair":
            slowdowns.append(
                Slowdown(
                    title: "Your \(device.rawValue) is a little warm",
                    fix: "Long runs may slow down if it gets warmer. Keep it out of the sun and off soft surfaces.",
                    symbol: "thermometer.medium"))
        case "Serious", "Critical":
            slowdowns.append(
                Slowdown(
                    title: "Your \(device.rawValue) is hot",
                    fix: "It runs slower until it cools. Pause training for a few minutes.",
                    symbol: "thermometer.high"))
        default: break
        }
        if info.isLowOnMemory {
            slowdowns.append(
                Slowdown(
                    title: "The app is almost out of memory",
                    fix: "Reset runs you no longer need, or lower the buffer size in training settings.",
                    symbol: "memorychip"))
        }
        return slowdowns
    }
}
