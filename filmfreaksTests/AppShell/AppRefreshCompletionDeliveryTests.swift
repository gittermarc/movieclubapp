import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppRefreshCompletionDeliveryTests {
    @Test func acceptedShellPullWaitsForTheReadWhenItsControlIsCancelled() async throws {
        let probe = AppRefreshIntegrationProbe(), gate = SnapshotBuildTestGate()
        probe.configureKnownGroup()
        probe.gate = gate
        probe.heldStage = "movies"
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        defer { gate.release(); coordinator.cancelAll(); try? probe.cleanup() }
        let context = probe.context
        let control = Task { @MainActor in
            await AppShellView.awaitUserPull(isCurrent: { probe.context == context }) {
                let result = await coordinator.request(reason: .pullToRefresh, context: context)
                #expect(gate.hasFinished)
                #expect(result.status == .succeeded)
                #expect(result.domains.count == 4)
            }
        }
        try await dataSafetyEventually("The accepted pull never reached the movie read.") { gate.isHolding }
        control.cancel()
        #expect(coordinator.lastResult == nil)
        #expect(probe.activeStages == 1)
        gate.release()
        let current = await control.value
        #expect(current)
        #expect(probe.discoveryCalls == 1)
        #expect(probe.stages == ["movies", "members", "movieNights", "goals"])
    }

    @Test func shellPullRejectsPrecancelledAndChangedActivations() async throws {
        let probe = AppRefreshIntegrationProbe(), gate = SnapshotBuildTestGate()
        defer { gate.release(); try? probe.cleanup() }
        let context = probe.context
        let cancelled = Task { @MainActor in
            await AppShellView.awaitUserPull(isCurrent: { true }) {
                Issue.record("A cancelled gesture started a read.")
            }
        }
        cancelled.cancel()
        let started = await cancelled.value
        #expect(!started)

        let active = Task { @MainActor in
            await AppShellView.awaitUserPull(isCurrent: { probe.context == context }) {
                await gate.wait()
            }
        }
        try await dataSafetyEventually("The accepted pull never entered its gate.") { gate.isHolding }
        probe.activate("22222222-2222-4222-8222-222222222222")
        probe.activate(context.groupId)
        gate.release()
        let current = await active.value
        #expect(!current)
    }

    @Test func completionIsDeliveredOnlyAfterEveryRequiredDomainHasFinished() async throws {
        let probe = AppRefreshIntegrationProbe(), gate = SnapshotBuildTestGate()
        probe.configureKnownGroup()
        probe.gate = gate
        probe.heldStage = "goals"
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        var delivered: [AppRefreshResult] = []
        var deliveredStages: [[String]] = []
        var activeStagesAtDelivery: [Int] = []
        coordinator.didComplete = { result in
            delivered.append(result)
            deliveredStages.append(probe.stages)
            activeStagesAtDelivery.append(probe.activeStages)
        }
        defer { gate.release(); coordinator.cancelAll(); try? probe.cleanup() }
        let context = probe.context
        let refresh = Task { await coordinator.request(reason: .startup, context: context) }
        try await dataSafetyEventually("The last required domain never reached its held read.") { gate.isHolding }
        #expect(probe.stages == ["movies", "members", "movieNights", "goals"])
        #expect(probe.activeStages == 1)
        #expect(delivered.isEmpty)
        #expect(coordinator.lastResult == nil)

        gate.release()
        let result = await refresh.value
        #expect(result.isSuccessful)
        #expect(result.context == context)
        #expect(result.domains.count == 4)
        #expect(result.domains.values.allSatisfy { $0 == .succeeded })
        #expect(delivered == [result])
        #expect(deliveredStages == [["movies", "members", "movieNights", "goals"]])
        #expect(activeStagesAtDelivery == [0])
    }

    @Test func aFailedRequiredReadDeliversOnlyAnUnsuccessfulCompletion() async throws {
        let probe = AppRefreshIntegrationProbe()
        probe.configureKnownGroup()
        let failure = DomainRefreshResult.failed(message: "Filmabende konnten nicht geladen werden.", retryAfter: nil)
        probe.stageResults["movieNights"] = failure
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        var delivered: [AppRefreshResult] = []
        coordinator.didComplete = { delivered.append($0) }
        defer { coordinator.cancelAll(); try? probe.cleanup() }

        let result = await coordinator.request(reason: .startup, context: probe.context)
        #expect(result.status == .failed)
        #expect(!result.isSuccessful)
        #expect(result.domains[.movieNights] == failure)
        #expect(result.domains.count == 4)
        #expect(probe.stages == ["movies", "members", "movieNights", "goals"])
        #expect(delivered == [result])
        #expect(delivered.allSatisfy { !$0.isSuccessful })
        #expect(probe.discoveryCalls == 1)
    }

    @Test func anActivationRoundTripCannotDeliverTheHeldOriginalCompletion() async throws {
        let probe = AppRefreshIntegrationProbe()
        let oldGate = SnapshotBuildTestGate(), freshGate = SnapshotBuildTestGate()
        probe.configureKnownGroup()
        probe.gate = oldGate
        probe.heldStage = "movies"
        probe.beforeStage = { stage in
            if stage == "goals" { await freshGate.wait() }
        }
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        var delivered: [AppRefreshResult] = []
        coordinator.didComplete = { delivered.append($0) }
        defer {
            oldGate.release(); freshGate.release(); coordinator.cancelAll()
            try? probe.cleanup()
        }
        let original = probe.context
        let old = Task { await coordinator.request(reason: .startup, context: original) }
        try await dataSafetyEventually("The original activation never reached its held read.") { oldGate.isHolding }
        probe.activate("22222222-2222-4222-8222-222222222222")
        coordinator.contextDidChange(probe.context)
        probe.activate(original.groupId)
        coordinator.contextDidChange(probe.context)
        let current = probe.context
        let fresh = Task { await coordinator.request(reason: .groupActivation, context: current) }
        oldGate.release()
        let oldResult = await old.value
        try await dataSafetyEventually("The fresh activation never reached its final held read.") { freshGate.isHolding }
        #expect(oldResult.status == .superseded)
        #expect(current.activationID != original.activationID)
        #expect(delivered.isEmpty)
        #expect(coordinator.lastResult == nil)

        freshGate.release()
        let freshResult = await fresh.value
        #expect(freshResult.isSuccessful)
        #expect(freshResult.context == current)
        #expect(delivered == [freshResult])
        #expect(delivered.allSatisfy { $0.context != original })
        #expect(coordinator.lastResult == freshResult)
        #expect(probe.contexts.dropFirst().allSatisfy { $0 == current })
        #expect(probe.maximumActiveStages == 1)
    }
}
