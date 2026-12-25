import SwiftUI

struct SystemCheckDetails: View {
    let info: DeviceInfo
    let speed: TrainingSpeed?
    @State private var isExpanded = false

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            SettingsRowGroup {
                if let speed {
                    row("Last checked", speed.measuredAt.formatted(date: .abbreviated, time: .shortened))
                }
                row("Temperature", info.thermalState)
                row("Low Power Mode", info.lowPowerMode ? "On" : "Off")
                row("App memory", DeviceInfo.memoryText(info.appFootprintBytes))
                row("MLX active", DeviceInfo.memoryText(info.mlxActiveBytes))
                row("MLX cache", DeviceInfo.memoryText(info.mlxCacheBytes))
                row("MLX peak", DeviceInfo.memoryText(info.mlxPeakBytes))
                row("Device memory", DeviceInfo.memoryText(info.physicalMemoryBytes))
                row("Recommended for the GPU", DeviceInfo.memoryText(info.recommendedMaxWorkingSetBytes))
                row("GPU", info.gpuName)
                row("CPU cores", info.cpuCores.formatted())
                row("Model", info.deviceModel)
                row("System", info.osVersion)
            }
            .padding(.top, 8)
        } label: {
            SettingsHeading(title: "Details")
        }
        .tint(AppColor.secondaryInk)
    }

    private func row(_ title: String, _ value: String) -> some View {
        SettingsRowLabel(title: title, value: value, accessory: .none)
            .foregroundStyle(AppColor.ink)
            .accessibilityElement(children: .combine)
    }
}
