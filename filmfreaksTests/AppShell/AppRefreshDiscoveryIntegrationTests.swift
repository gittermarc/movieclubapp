import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppRefreshDiscoveryIntegrationTests {
    @Test func localSettingsRetryRetainsTheExistingRatingRetryAndWriterFlushWithoutClaimingADomainRead() async throws {
        let probe = AppRefreshIntegrationProbe()
        probe.activate(nil)
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        defer { coordinator.cancelAll(); try? probe.cleanup() }

        let result = await coordinator.request(reason: .settingsRetry, context: probe.context)

        #expect(result.status == .localOnly && result.isSuccessful)
        #expect(result.domains.isEmpty && probe.stages.isEmpty)
        #expect(probe.flushes == [true])
    }

    @Test func offlineColdStartKeepsTheStoredGroupAndProfileAndReconnectReadsInTheSameRun() async throws {
        let probe = AppRefreshIntegrationProbe()
        probe.configureKnownGroup()
        probe.online = false
        probe.reader.accountFailure = GroupDiscoveryTestFixtures.temporary
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        defer { coordinator.cancelAll(); try? probe.cleanup() }
        let originalContext = probe.context
        let cached = GroupContextStore.loadDict(defaults: probe.resources.defaults)

        let offline = await coordinator.request(reason: .startup, context: originalContext)

        #expect(!offline.isSuccessful)
        #expect(probe.stages.isEmpty)
        #expect(probe.groups.discovery.entry(for: originalContext.groupId!)?.availability == .lastKnown)
        #expect(GroupContextStore.loadDict(defaults: probe.resources.defaults) == cached)
        #expect(probe.resources.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId) == originalContext.groupId)
        #expect(probe.resources.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.selectedUserName) == "Marc")
        #expect(probe.context == originalContext)

        probe.reader.accountFailure = nil
        probe.online = true
        coordinator.networkDidChange(isConnected: true)
        try await probe.finished.wait(for: 4)

        #expect(probe.groups.discovery.availability(for: originalContext.groupId!) == .verified)
        #expect(probe.stages == ["movies", "members", "movieNights", "goals"])
        #expect(probe.maximumActiveStages == 1)
        #expect(probe.context == originalContext)
        #expect(probe.resources.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.selectedUserName) == "Marc")
    }

    @Test func unknownAccountIsNotAnEmptySuccessAndAnExplicitRetryCanRecover() async throws {
        let probe = AppRefreshIntegrationProbe()
        probe.configureKnownGroup()
        probe.reader.account = .couldNotDetermine
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        defer { coordinator.cancelAll(); try? probe.cleanup() }

        let unknown = await coordinator.request(reason: .startup, context: probe.context)
        #expect(!unknown.isSuccessful)
        #expect(unknown.discovery?.isConfirmedEmpty == false)
        #expect(probe.reader.requestedScopes.isEmpty)
        #expect(probe.stages.isEmpty)

        probe.reader.account = .available
        let recovered = await coordinator.request(reason: .settingsRetry, context: probe.context)
        #expect(recovered.isSuccessful)
        #expect(recovered.domains.count == 4)
        #expect(probe.stages == ["movies", "members", "movieNights", "goals"])
        #expect(probe.flushes.contains(true))
    }

    @Test func aConfirmedEmptyDiscoveryAndATemporaryFailureHaveDistinctCompletionResults() async throws {
        let empty = AppRefreshIntegrationProbe(), failed = AppRefreshIntegrationProbe()
        empty.activate(nil)
        failed.activate(nil)
        failed.reader.accountFailure = GroupDiscoveryTestFixtures.temporary
        let first = AppRefreshCoordinator(services: empty.services(), maxAutomaticRetries: 0)
        let second = AppRefreshCoordinator(services: failed.services(), maxAutomaticRetries: 0)
        defer {
            first.cancelAll(); second.cancelAll()
            try? empty.cleanup(); try? failed.cleanup()
        }

        let success = await first.request(reason: .startup, context: empty.context)
        let failure = await second.request(reason: .startup, context: failed.context)

        #expect(success.discovery?.isConfirmedEmpty == true)
        #expect(failure.discovery?.isConfirmedEmpty == false)
        #expect(failure.discovery?.phase == .failed)
        #expect(failure.discovery?.accountProblem != nil)
        #expect(!failure.isSuccessful)
        #expect(failure.status == .failed || failure.status == .blocked)
        #expect(failed.stages.isEmpty)
    }

    @Test func aVerifiedRelevantGroupCanRefreshDespiteFailureOfTheOtherScope() async throws {
        let probe = AppRefreshIntegrationProbe()
        probe.configureKnownGroup()
        probe.reader.sharedFailure = GroupDiscoveryTestFixtures.temporary
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        defer { coordinator.cancelAll(); try? probe.cleanup() }

        let result = await coordinator.request(reason: .startup, context: probe.context)

        #expect(result.discovery?.phase == .partial)
        #expect(result.discovery?.availability(for: probe.context.groupId!) == .verified)
        #expect(result.isSuccessful)
        #expect(result.domains.count == 4)
        #expect(probe.maximumActiveStages == 1)
    }

    @Test func aUUIDWithoutConfirmedRoutingNeverReachesAnyDomainReaderOrPublicFallback() async throws {
        let probe = AppRefreshIntegrationProbe()
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        defer { coordinator.cancelAll(); try? probe.cleanup() }

        let result = await coordinator.request(reason: .startup, context: probe.context)

        #expect(result.status == .blocked)
        #expect(result.discovery?.isConfirmedEmpty == true)
        #expect(probe.stages.isEmpty)
        #expect(GroupContextStore.context(forGroupId: probe.context.groupId!, defaults: probe.resources.defaults) == nil)
        #expect(result.domains.isEmpty)

        probe.reader.add(GroupDiscoveryTestFixtures.context())
        let recovered = await coordinator.request(reason: .groupsRetry, context: probe.context)
        #expect(recovered.isSuccessful)
        #expect(probe.stages.count == 4)
    }

    @Test func anActualDomainFailureCannotBecomeSuccessfulBecauseItsFunctionReturned() async throws {
        let probe = AppRefreshIntegrationProbe()
        probe.configureKnownGroup()
        let failure = DomainRefreshResult.failed(message: "Mitglieder konnten nicht geladen werden.", retryAfter: 7)
        probe.stageResults["members"] = failure
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        defer { coordinator.cancelAll(); try? probe.cleanup() }

        let result = await coordinator.request(reason: .pullToRefresh, context: probe.context)

        #expect(!result.isSuccessful)
        #expect(result.status == .failed)
        #expect(result.domains[.members] == failure)
        #expect(result.problem?.message.contains("Mitglieder") == true)
    }

    @Test func aSkippedRequiredDomainCannotDeclareTheAppRefreshSuccessful() async throws {
        let probe = AppRefreshIntegrationProbe()
        probe.configureKnownGroup()
        probe.stageResults["movies"] = .skipped
        let coordinator = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        defer { coordinator.cancelAll(); try? probe.cleanup() }

        let result = await coordinator.request(reason: .push, context: probe.context)

        #expect(!result.isSuccessful)
        #expect(result.status == .failed)
        #expect(result.domains[.movies] == .skipped)
        #expect(result.problem != nil)
    }
}
