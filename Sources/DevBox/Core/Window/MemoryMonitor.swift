import Combine
import Darwin
import Foundation

@MainActor
final class MemoryMonitor: ObservableObject {
    @Published private(set) var formattedMemory: String = "-- MB"
    private var timer: Timer?

    init() {
        refresh()
    }

    func startMonitoring() {
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        let bytes = Self.currentFootprintBytes()
        let mb = Double(bytes) / (1024.0 * 1024.0)
        formattedMemory = String(format: "%.1f MB", mb)
    }

    private static func currentFootprintBytes() -> UInt64 {
        var vmInfo = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size) / 4
        let vmResult = withUnsafeMutablePointer(to: &vmInfo) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        if vmResult == KERN_SUCCESS, vmInfo.phys_footprint > 0 {
            return vmInfo.phys_footprint
        }

        var basicInfo = mach_task_basic_info()
        var basicCount = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size) / 4
        let basicResult = withUnsafeMutablePointer(to: &basicInfo) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(basicCount)) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &basicCount)
            }
        }
        if basicResult == KERN_SUCCESS {
            return basicInfo.resident_size
        }
        return 0
    }
}
