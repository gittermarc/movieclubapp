import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppRefreshRetryIntegrationTests {
    @Test func settingsRatingRetryIntentAlsoSurvivesOfflineFailureUntilReconnect() async throws {
        let probe = AppRefreshIntegrationProbe()
        probe.configureKnownGroup()
        probe.online = false
        probe.reader.accountFailure = GroupDiscoveryTestFixtures.temporary
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        defer { coordinator.cancelAll(); try? probe.cleanup() }

        let failure = await coordinator.request(reason: .settingsRetry, context: probe.context)
        #expect(!failure.isSuccessful)
        #expect(probe.flushes.isEmpty)
        probe.reader.accountFailure = nil
        probe.online = true
        coordinator.networkDidChange(isConnected: true)
        try await probe.finished.wait(for: 4)

        #expect(coordinator.lastResult?.isSuccessful == true)
        #expect(probe.flushes == [true])
        #expect(probe.discoveryCalls == 2)
    }

    @Test func settingsRatingRetryIntentSurvivesAnInitiallyUnavailableAccountUntilAutomaticRecovery() async throws {
        let probe = AppRefreshIntegrationProbe(), retryGate = SnapshotBuildTestGate()
        let retryEntered = TestEventCounter()
        probe.configureKnownGroup()
        probe.reader.accountFailure = GroupDiscoveryTestFixtures.temporary
        probe.sleep = { _ in
            retryEntered.increment()
            await retryGate.wait()
        }
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 1)
        defer { retryGate.release(); coordinator.cancelAll(); try? probe.cleanup() }

        let initial = await coordinator.request(reason: .settingsRetry, context: probe.context)
        #expect(!initial.isSuccessful)
        #expect(probe.flushes.isEmpty)
        try await retryEntered.wait()
        probe.reader.accountFailure = nil
        retryGate.release()
        try await probe.finished.wait(for: 4)

        #expect(coordinator.lastResult?.isSuccessful == true)
        #expect(probe.flushes == [true])
        #expect(probe.discoveryCalls == 2)
        #expect(probe.stages.count == 4)
    }

    @Test func automaticTemporaryFailureRetriesAreBoundedAndRespectTheCloudRetryHint() async throws {
        let probe = AppRefreshIntegrationProbe()
        probe.configureKnownGroup()
        probe.reader.accountFailure = GroupDiscoveryTestFixtures.temporary
        var delays: [TimeInterval] = []
        probe.sleep = { delays.append($0) }
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 2)
        defer { coordinator.cancelAll(); try? probe.cleanup() }

        let initial = await coordinator.request(reason: .startup, context: probe.context)
        #expect(!initial.isSuccessful)
        try await dataSafetyEventually("The two bounded automatic attempts never completed") {
            probe.discoveryCalls == 3 && !coordinator.isRefreshing
        }

        #expect(delays.count == 2)
        #expect(delays.allSatisfy { $0 >= 2 })
        #expect(probe.stages.isEmpty)
        #expect(coordinator.lastResult?.status == .failed)
        #expect(probe.resources.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.selectedUserName) == "Marc")
        #expect(probe.context.groupId == GroupDiscoveryTestFixtures.context().id)
    }

    @Test func cancellingThePendingRetryPreventsItsReadEvenWhenTheSleeperReturnsLate() async throws {
        let probe = AppRefreshIntegrationProbe(), retryGate = SnapshotBuildTestGate()
        let entered = TestEventCounter(), returned = TestEventCounter()
        probe.configureKnownGroup()
        probe.reader.accountFailure = GroupDiscoveryTestFixtures.temporary
        probe.sleep = { _ in
            entered.increment()
            await retryGate.wait()
            returned.increment()
        }
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 2)
        defer { retryGate.release(); coordinator.cancelAll(); try? probe.cleanup() }

        let failure = await coordinator.request(reason: .startup, context: probe.context)
        #expect(!failure.isSuccessful)
        try await entered.wait()
        #expect(probe.discoveryCalls == 1)
        coordinator.cancelPending()
        retryGate.release()
        try await returned.wait()

        #expect(probe.discoveryCalls == 1)
        #expect(probe.stages.isEmpty)
        #expect(coordinator.lastResult?.status == .failed)
        #expect(probe.groups.discovery.entry(for: probe.context.groupId!)?.availability == .lastKnown)
    }

    @Test func aReconnectJoinsThePendingRetryInsteadOfStartingParallelCascades() async throws {
        let probe = AppRefreshIntegrationProbe(), retryGate = SnapshotBuildTestGate()
        let retryEntered = TestEventCounter()
        probe.configureKnownGroup()
        probe.reader.accountFailure = GroupDiscoveryTestFixtures.temporary
        probe.sleep = { _ in
            retryEntered.increment()
            await retryGate.wait()
        }
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 2)
        defer { retryGate.release(); coordinator.cancelAll(); try? probe.cleanup() }
        _ = await coordinator.request(reason: .startup, context: probe.context)
        try await retryEntered.wait()

        probe.reader.accountFailure = nil
        coordinator.networkDidChange(isConnected: false)
        coordinator.networkDidChange(isConnected: true)
        coordinator.networkDidChange(isConnected: true)
        try await probe.finished.wait(for: 4)
        retryGate.release()

        #expect(probe.discoveryCalls == 2)
        #expect(probe.stages == ["movies", "members", "movieNights", "goals"])
        #expect(probe.maximumActiveStages == 1)
        #expect(coordinator.lastResult?.isSuccessful == true)
    }
}
