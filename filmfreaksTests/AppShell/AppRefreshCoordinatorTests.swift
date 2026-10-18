import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppRefreshCoordinatorTests {
    @Test func awaitedUserRefreshDoesNotFinishBeforeTheSharedCascade() async throws {
        let coordinator = AppRefreshCoordinator()
        let gate = SnapshotBuildTestGate()
        let probe = RefreshCascadeProbe()
        defer { gate.release(); coordinator.cancelPending() }
        let refresh = Task { @MainActor in
            await coordinator.refreshNow {
                probe.begin("user")
                await gate.wait()
                probe.end()
            }
            probe.returned = true
        }
        try await dataSafetyEventually("The shared user refresh never reached its asynchronous gate") { gate.isHolding }
        #expect(!probe.returned)
        #expect(probe.activeCount == 1)
        gate.release()
        await refresh.value
        #expect(probe.returned)
        #expect(probe.activeCount == 0)
        #expect(probe.executions == ["user"])
    }

    @Test func concurrentRefreshRequestsQueueOneLatestCascadeWithoutOverlap() async throws {
        let coordinator = AppRefreshCoordinator()
        let gate = SnapshotBuildTestGate()
        let probe = RefreshCascadeProbe()
        let entered = TestEventCounter()
        defer { gate.release(); coordinator.cancelPending() }
        let initial = Task { @MainActor in
            await coordinator.refreshNow {
                probe.begin("initial")
                await gate.wait()
                probe.end()
            }
        }
        try await dataSafetyEventually("The first coordinated refresh never began") { gate.isHolding }
        let superseded = Task { @MainActor in
            entered.increment()
            await coordinator.refreshNow {
                probe.begin("superseded context")
                probe.end()
            }
        }
        try await entered.wait(for: 1)
        let latest = Task { @MainActor in
            entered.increment()
            await coordinator.refreshNow {
                probe.begin("latest context")
                probe.end()
            }
        }
        try await entered.wait(for: 2)
        #expect(probe.executions == ["initial"])
        gate.release()
        await initial.value
        await superseded.value
        await latest.value
        #expect(probe.executions == ["initial", "latest context"])
        #expect(probe.maximumActiveCount == 1)
        #expect(probe.activeCount == 0)
    }

    @Test func immediateRefreshReplacesThePendingDebouncedResumeAction() async {
        let coordinator = AppRefreshCoordinator()
        let probe = RefreshCascadeProbe()
        coordinator.triggerRefresh(debounceSeconds: 30) {
            probe.begin("old resume context")
            probe.end()
        }
        await coordinator.refreshNow {
            probe.begin("current user context")
            probe.end()
        }
        coordinator.cancelPending()
        #expect(probe.executions == ["current user context"])
        #expect(probe.maximumActiveCount == 1)
    }
}

@MainActor
private final class RefreshCascadeProbe {
    private(set) var executions: [String] = []
    private(set) var activeCount = 0
    private(set) var maximumActiveCount = 0
    var returned = false

    func begin(_ label: String) {
        executions.append(label)
        activeCount += 1
        maximumActiveCount = max(maximumActiveCount, activeCount)
    }

    func end() { activeCount -= 1 }
}
