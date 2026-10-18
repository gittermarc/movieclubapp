import Foundation
import Testing

@MainActor
struct SnapshotBuildTestGateTests {
    @Test func suspendedBuildsLeaveTheExecutorAvailableForOtherWork() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let builds = (0..<32).map { _ in Task.detached { await gate.wait() } }
        try await dataSafetyEventually("All snapshot builds must reach the asynchronous gate.") {
            gate.pendingWaitCount == builds.count
        }

        let independentResult = await Task.detached { 42 }.value
        #expect(independentResult == 42)
        #expect(!gate.hasFinished)

        gate.release()
        for build in builds { await build.value }
        #expect(gate.pendingWaitCount == 0)
        #expect(gate.hasFinished)
    }

    @Test func cancellationStillAllowsTheLateResultToReachTheModelsAdoptionGuard() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let build = Task.detached {
            await gate.holdFirstBuild()
            return "late snapshot"
        }
        try await dataSafetyEventually("The first snapshot build must reach the gate.") { gate.isHolding }
        build.cancel()
        #expect(!gate.hasFinished)

        gate.release()
        let result = await build.value
        #expect(result == "late snapshot")
        #expect(gate.hasFinished)
    }

}
