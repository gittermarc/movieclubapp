import Foundation
@testable import filmfreaks

/// Cancellation intentionally leaves held replies pending, so obsolete callbacks
/// can arrive after a later generation has already completed.
actor SettingsCacheReplyGate<Value: Sendable> {
    private(set) var callCount = 0
    private var replies: [Int: CheckedContinuation<Value, Never>] = [:]
    private var starts: [(Int, CheckedContinuation<Void, Never>)] = []

    func call() async -> Value {
        callCount += 1
        let index = callCount
        return await withCheckedContinuation { continuation in
            replies[index] = continuation
            let ready = starts.filter { $0.0 <= callCount }
            starts.removeAll { $0.0 <= callCount }
            for waiter in ready { waiter.1.resume() }
        }
    }

    func waitForCall(_ count: Int) async {
        guard callCount < count else { return }
        await withCheckedContinuation { starts.append((count, $0)) }
    }

    func finish(_ index: Int, with value: Value) {
        precondition(replies[index] != nil, "Reply must have started before release")
        replies.removeValue(forKey: index)?.resume(returning: value)
    }
}

@MainActor
final class SettingsCacheTestSignal {
    private var signaled = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func signal() {
        signaled = true
        let ready = waiters
        waiters.removeAll()
        for waiter in ready { waiter.resume() }
    }

    func wait() async {
        guard !signaled else { return }
        await withCheckedContinuation { waiters.append($0) }
    }
}

@MainActor
struct SettingsCacheLifecycleFixture {
    let reads: SettingsCacheReplyGate<SettingsCacheMeasurement?>
    let clears: SettingsCacheReplyGate<Void>
    let cleared: SettingsCacheTestSignal
    let service: SettingsCacheService

    init() {
        let reads = SettingsCacheReplyGate<SettingsCacheMeasurement?>()
        let clears = SettingsCacheReplyGate<Void>()
        self.reads = reads
        self.clears = clears
        cleared = SettingsCacheTestSignal()
        service = SettingsCacheService(read: { await reads.call() },
                                       clear: { await clears.call() })
    }

    func finishClear() async {
        let cleared = cleared
        let observation = service.observe { didClear in
            if didClear { cleared.signal() }
        }
        await clears.waitForCall(1)
        await clears.finish(1, with: Void())
        await cleared.wait()
        service.stopObserving(observation)
    }
}
