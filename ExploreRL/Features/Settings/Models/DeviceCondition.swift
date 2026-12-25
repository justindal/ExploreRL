struct DeviceCondition: Equatable {
    let title: String
    let detail: String
    let shortTitle: String

    init(info: DeviceInfo, device: String) {
        let temperature =
            switch info.thermalState {
            case "Nominal": "running cool"
            case "Fair": "a little warm"
            case "Serious", "Critical": "running hot"
            default: "temperature unknown"
            }
        detail = "\(device), \(temperature)"
        if info.gpuName == "Unavailable" {
            title = "GPU unavailable"
            shortTitle = "GPU unavailable"
        } else if info.thermalState == "Serious" || info.thermalState == "Critical" {
            title = "Let it cool down first"
            shortTitle = "Hot"
        } else if info.lowPowerMode {
            title = "Low Power Mode is on"
            shortTitle = "Low Power"
        } else {
            title = "Ready to train"
            shortTitle = "Ready"
        }
    }
}
