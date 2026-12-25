import Foundation
import MLX
import Metal

#if os(iOS)
    import os
#endif

extension DeviceInfo {
    static func current(includesMLX: Bool) -> DeviceInfo {
        var info = DeviceInfo()

        if let metalDevice = MTLCreateSystemDefaultDevice() {
            info.gpuName = metalDevice.name
            info.recommendedMaxWorkingSetBytes = UInt64(metalDevice.recommendedMaxWorkingSetSize)
        }

        let process = ProcessInfo.processInfo
        info.cpuCores = process.activeProcessorCount
        info.physicalMemoryBytes = process.physicalMemory
        info.lowPowerMode = process.isLowPowerModeEnabled
        info.osVersion = process.operatingSystemVersionString
        info.deviceModel = machineIdentifier()
        info.thermalState =
            switch process.thermalState {
            case .nominal: "Nominal"
            case .fair: "Fair"
            case .serious: "Serious"
            case .critical: "Critical"
            @unknown default: "Unknown"
            }

        if includesMLX, info.gpuName != "Unavailable" {
            let memory = Memory.snapshot()
            info.mlxActiveBytes = memory.activeMemory
            info.mlxCacheBytes = memory.cacheMemory
            info.mlxPeakBytes = memory.peakMemory
        }
        info.appFootprintBytes = appFootprint()
        #if os(iOS)
            let available = os_proc_available_memory()
            info.availableMemoryBytes = available > 0 ? UInt64(available) : nil
        #endif
        return info
    }

    private static func appFootprint() -> UInt64? {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(
            MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return result == KERN_SUCCESS ? info.phys_footprint : nil
    }

    private static func machineIdentifier() -> String {
        #if os(macOS)
            sysctlString("hw.model") ?? sysctlString("machdep.cpu.brand_string") ?? "Unknown"
        #else
            sysctlString("hw.machine") ?? "Unknown"
        #endif
    }

    private static func sysctlString(_ key: String) -> String? {
        var size: size_t = 0
        guard sysctlbyname(key, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var value = [CChar](repeating: 0, count: Int(size))
        guard sysctlbyname(key, &value, &size, nil, 0) == 0 else { return nil }
        let bytes = value.map { UInt8(bitPattern: $0) }
        let endIndex = bytes.firstIndex(of: 0) ?? bytes.endIndex
        return String(decoding: bytes[..<endIndex], as: UTF8.self)
    }
}
