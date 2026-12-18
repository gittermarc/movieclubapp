#if DEBUG && targetEnvironment(simulator)
import Dispatch
import Foundation
import Synchronization

/// A meter belongs to a single isolated consumer. Only its injected rank
/// closure installs the task-local value. The neutral preview stays separate.
nonisolated final class DiscoveryMeasurementMeter: Sendable {
    @TaskLocal static var active: DiscoveryMeasurementMeter?
    private let state = Mutex(Snapshot())

    func mark() -> UInt64 { DispatchTime.now().uptimeNanoseconds }

    func record(_ key: String, since start: UInt64?) {
        guard let start else { return }
        let elapsed = Double(mark() - start) / 1_000_000
        state.withLock { $0.readings[key, default: 0] += elapsed }
    }

    func count(_ key: String) {
        state.withLock { $0.readings[key, default: 0] += 1 }
    }

    func fetch(_ seed: Int) {
        state.withLock { $0.seeds.append(seed) }
    }

    nonisolated struct Snapshot: Sendable {
        var readings = [String: Double]()
        var seeds = [Int]()
        var subscriptions: Double { readings["subscriptions", default: 0] }
        var diskHits: Double { readings["diskHits", default: 0] }
        var ranks: Double { readings["rankRuns", default: 0] }
    }

    func snapshot() -> Snapshot {
        state.withLock { $0 }
    }
}
#endif
