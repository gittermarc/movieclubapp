import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppRefreshConcurrencyIntegrationTests {
    @Test func routingChangedDuringAnAlreadyForcedReadQueuesOneFreshSuccessorAndAwaitsIt() async throws {
        let probe = AppRefreshIntegrationProbe(), gate = SnapshotBuildTestGate()
        probe.configureKnownGroup()
        probe.gate = gate
        probe.heldStage = "movies"
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        let first = Task { await coordinator.request(reason: .pullToRefresh, context: probe.context) }
        defer { gate.release(); coordinator.cancelAll(); try? probe.cleanup() }
        try await dataSafetyEventually("The original forced read never reached the gate") { gate.isHolding }
        var updated = GroupDiscoveryTestFixtures.context()
        updated.name = "Aktuelles Routing"
        probe.reader.roots[updated.zoneName] = updated
        GroupContextStore.upsert(updated, defaults: probe.resources.defaults, notificationCenter: probe.notificationCenter)
        let entered = TestEventCounter()
        let successor = Task {
            entered.increment()
            return await coordinator.request(reason: .routingChanged, context: probe.context)
        }
        try await entered.wait()
        #expect(probe.discoveryCalls == 1)
        gate.release()
        let initialResult = await first.value
        let freshResult = await successor.value
        #expect(initialResult.isSuccessful && freshResult.isSuccessful)
        #expect(probe.discoveryCalls == 2)
        #expect(probe.stages == ["movies", "movies", "members", "movieNights", "goals"])
        #expect(probe.maximumActiveStages == 1)
    }

    @Test func cancellingOneWaiterDoesNotFinishOrCancelTheSharedReadForOtherWindows() async throws {
        let probe = AppRefreshIntegrationProbe(), gate = SnapshotBuildTestGate()
        let entered = TestEventCounter()
        probe.configureKnownGroup()
        probe.gate = gate
        probe.heldStage = "movies"
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        defer { gate.release(); coordinator.cancelAll(); try? probe.cleanup() }
        var firstReturned = false
        let first = Task { @MainActor in
            let result = await coordinator.request(reason: .settingsRetry, context: probe.context)
            firstReturned = true
            return result
        }
        try await dataSafetyEventually("The shared refresh never reached its gate") { gate.isHolding }
        let cancelled = Task { @MainActor in
            entered.increment()
            return await coordinator.request(reason: .pullToRefresh, context: probe.context)
        }
        try await entered.wait()
        cancelled.cancel()
        let cancelledResult = await cancelled.value

        #expect(cancelledResult.status == .superseded)
        #expect(!firstReturned)
        #expect(probe.activeStages == 1)
        #expect(probe.discoveryCalls == 1)
        gate.release()
        let finished = await first.value
        #expect(finished.isSuccessful)
        #expect(firstReturned)
        #expect(probe.discoveryCalls == 1)
        #expect(probe.stages.count == 4)
    }

    @Test func concurrentStartupActivationAndWindowRequestsShareOneSuitablePass() async throws {
        let probe = AppRefreshIntegrationProbe(), gate = SnapshotBuildTestGate()
        probe.configureKnownGroup()
        probe.gate = gate
        probe.heldStage = "movies"
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        let entered = TestEventCounter()
        defer { gate.release(); coordinator.cancelAll(); try? probe.cleanup() }
        let startup = Task { @MainActor in
            await coordinator.request(reason: .startup, context: probe.context)
        }
        try await dataSafetyEventually("The coordinated startup did not reach its movie gate") { gate.isHolding }
        let joiners = (0..<8).map { index in
            Task { @MainActor in
                entered.increment()
                return await coordinator.request(
                    reason: index.isMultiple(of: 2) ? .appActivation : .groupsVisible,
                    context: probe.context
                )
            }
        }
        try await entered.wait(for: 8)
        #expect(probe.discoveryCalls == 1)
        #expect(probe.stages == ["movies"])
        #expect(probe.activeStages == 1)

        gate.release()
        let initial = await startup.value
        #expect(initial.isSuccessful)
        for task in joiners {
            let joined = await task.value
            #expect(joined == initial)
        }
        #expect(probe.discoveryCalls == 1)
        #expect(probe.stages == ["movies", "members", "movieNights", "goals"])
        #expect(probe.maximumActiveStages == 1)
    }

    @Test func settingsAndPullToRefreshAwaitOneStrongerSuccessorOfAWeakRunningPass() async throws {
        let probe = AppRefreshIntegrationProbe()
        let firstGate = SnapshotBuildTestGate(), secondGate = SnapshotBuildTestGate()
        probe.configureKnownGroup()
        var moviePasses = 0
        probe.beforeStage = { stage in
            guard stage == "movies" else { return }
            moviePasses += 1
            if moviePasses == 1 { await firstGate.wait() }
            else if moviePasses == 2 { await secondGate.wait() }
        }
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        let entered = TestEventCounter()
        var settingsReturned = false, pullReturned = false
        defer {
            firstGate.release(); secondGate.release(); coordinator.cancelAll()
            try? probe.cleanup()
        }
        let initial = Task { @MainActor in
            await coordinator.request(reason: .startup, context: probe.context)
        }
        try await dataSafetyEventually("The weak initial pass never began") { firstGate.isHolding }
        let settings = Task { @MainActor in
            entered.increment()
            let result = await coordinator.request(reason: .settingsRetry, context: probe.context)
            settingsReturned = true
            return result
        }
        let pull = Task { @MainActor in
            entered.increment()
            let result = await coordinator.request(reason: .pullToRefresh, context: probe.context)
            pullReturned = true
            return result
        }
        try await entered.wait(for: 2)
        #expect(!settingsReturned && !pullReturned)
        #expect(probe.discoveryCalls == 1)
        firstGate.release()
        try await dataSafetyEventually("The required fresh successor never began") { secondGate.isHolding }
        #expect(!settingsReturned && !pullReturned)
        #expect(probe.discoveryCalls == 2)
        #expect(probe.maximumActiveStages == 1)

        secondGate.release()
        let settingsResult = await settings.value
        let pullResult = await pull.value
        _ = await initial.value
        #expect(settingsResult.isSuccessful && pullResult.isSuccessful)
        #expect(settingsResult == pullResult)
        #expect(settingsReturned && pullReturned)
        #expect(moviePasses == 2)
        #expect(probe.discoveryCalls == 2)
        #expect(probe.stages.count == 8)
        #expect(probe.flushes.contains(true))
    }

    @Test func accountAndGroupAToBToACannotPublishTheFirstActivationAfterItsGate() async throws {
        let probe = AppRefreshIntegrationProbe(), gate = SnapshotBuildTestGate()
        probe.configureKnownGroup()
        probe.gate = gate
        probe.heldStage = "movies"
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        let original = probe.context
        defer { gate.release(); coordinator.cancelAll(); try? probe.cleanup() }
        let old = Task { @MainActor in
            await coordinator.request(reason: .startup, context: original)
        }
        try await dataSafetyEventually("The old activation never reached its held read") { gate.isHolding }
        probe.activate("22222222-2222-4222-8222-222222222222")
        coordinator.contextDidChange(probe.context)
        probe.activate(original.groupId)
        coordinator.contextDidChange(probe.context)
        coordinator.accountDidChange()
        let current = probe.context
        let fresh = Task { @MainActor in
            await coordinator.request(reason: .accountChanged, context: current)
        }
        gate.release()
        let oldResult = await old.value
        let freshResult = await fresh.value

        #expect(oldResult.status == .superseded)
        #expect(freshResult.isSuccessful)
        #expect(freshResult.context == current)
        #expect(current.activationID != original.activationID)
        #expect(probe.invalidations >= 1)
        #expect(probe.maximumActiveStages == 1)
        #expect(probe.stages == ["movies", "movies", "members", "movieNights", "goals"])
        #expect(probe.contexts.dropFirst().allSatisfy { $0 == current })
        #expect(coordinator.lastResult?.context == current)
    }

    @Test func lateAccountFailureCannotReplaceTheNewSessionsSuccessfulDiscovery() async throws {
        let probe = AppRefreshIntegrationProbe(), accountGate = SnapshotBuildTestGate()
        probe.configureKnownGroup()
        probe.reader.accountFailure = GroupDiscoveryTestFixtures.temporary
        probe.reader.beforeAccount = { await accountGate.holdFirstBuild() }
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        defer { accountGate.release(); coordinator.cancelAll(); try? probe.cleanup() }
        let old = Task { @MainActor in
            await coordinator.request(reason: .startup, context: probe.context)
        }
        try await dataSafetyEventually("The old account read did not reach its held response") { accountGate.isHolding }
        probe.reader.accountFailure = nil
        coordinator.accountDidChange()
        let new = Task { @MainActor in
            await coordinator.request(reason: .accountChanged, context: probe.context)
        }
        accountGate.release()
        let oldResult = await old.value
        let recovered = await new.value

        #expect(oldResult.status == .superseded)
        #expect(recovered.isSuccessful)
        #expect(probe.groups.discovery.accountProblem == nil)
        #expect(probe.groups.discovery.availability(for: probe.context.groupId!) == .verified)
        #expect(coordinator.lastResult?.status == .succeeded)
        #expect(probe.stages.count == 4)
    }
}
