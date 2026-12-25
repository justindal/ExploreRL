import Foundation

struct DeviceInfo {
    var gpuName = "Unavailable"
    var deviceModel = "Unknown"
    var osVersion = ProcessInfo.processInfo.operatingSystemVersionString
    var cpuCores = 0
    var physicalMemoryBytes: UInt64 = 0
    var recommendedMaxWorkingSetBytes: UInt64?
    var thermalState = "Unknown"
    var lowPowerMode = false
    var mlxActiveBytes: Int?
    var mlxCacheBytes: Int?
    var mlxPeakBytes: Int?
    var appFootprintBytes: UInt64?
    var availableMemoryBytes: UInt64?

    var isLowOnMemory: Bool {
        availableMemoryBytes.map { $0 < 400_000_000 } ?? false
    }

    static func memoryText(_ bytes: (some BinaryInteger)?) -> String {
        bytes.map { Int64($0).formatted(.byteCount(style: .memory)) } ?? "Unavailable"
    }
}
