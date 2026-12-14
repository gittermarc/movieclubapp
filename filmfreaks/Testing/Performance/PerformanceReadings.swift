#if DEBUG
import Darwin
import Dispatch
import Foundation

/// Uptime intervals are local to the app process. RSS is a point sample of
/// resident bytes, not a peak, a cache size or the process's physical footprint.
@MainActor
final class PerformanceReadings {
    private let origin = DispatchTime.now()
    private var start: DispatchTime?
    private var movieStart: DispatchTime?
    private var persistenceMS: Double = 0
    private(set) var values = ["dataVersion": Double(PerformanceCollection.version)]

    init() { resident("rssStartBytes") }

    func persistenceFinished(since start: DispatchTime) {
        persistenceMS = milliseconds(since: start)
        values["persistenceMS"] = persistenceMS
    }

    func storesStarted() { start = .now() }
    func movieStarted() { movieStart = .now() }

    func movieFinished() {
        if let movieStart { values["movieStoreMS"] = milliseconds(since: movieStart) }
    }

    func storesFinished() {
        if let start { values["storeMS"] = persistenceMS + milliseconds(since: start) }
    }

    func milestone(_ key: String) {
        if values[key] == nil { values[key] = milliseconds(since: origin) }
    }

    func record(_ measurements: [String: Double]) {
        values.merge(measurements) { old, _ in old }
    }

    func resident(_ key: String) {
        var info = mach_task_basic_info()
        let capacity = MemoryLayout.size(ofValue: info) / MemoryLayout<integer_t>.size
        var count = mach_msg_type_number_t(capacity)
        let result = withUnsafeMutablePointer(to: &info) { buffer in
            buffer.withMemoryRebound(to: integer_t.self, capacity: capacity) { pointer in
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), pointer, &count)
            }
        }
        if result == KERN_SUCCESS { values[key] = Double(info.resident_size) }
    }

    private func milliseconds(since start: DispatchTime) -> Double {
        Double(DispatchTime.now().uptimeNanoseconds - start.uptimeNanoseconds) / 1_000_000
    }
}
#endif
