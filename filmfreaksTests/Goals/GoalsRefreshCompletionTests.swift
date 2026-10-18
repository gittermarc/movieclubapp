import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct GoalsRefreshCompletionTests {
    @Test func typedResultReportsTheActualReadFailure() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "GoalsRefresh.failure")
        let store = GoalsStore(userDefaults: suite.defaults, cloudStore: FailingGoalsRead())
        let context = domainTestContext("group-a")
        store.activate(context: context)
        let result = await store.syncFromCloudResult(context: context)
        if case .failed = result {} else { Issue.record("A failed goals read must not appear successful.") }
        #expect(store.syncCount == 0)
        #expect(suite.defaults.data(forKey: store.yearlyGoalsStorageKey(for: "group-a")) == nil)
    }

    @Test func accountInvalidationRejectsAnOtherwiseMatchingGoalsResult() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "GoalsRefresh.account")
        let cloud = GoalsContextCloud()
        cloud.holdYearly = true
        defer { cloud.releaseAll() }
        let store = GoalsStore(userDefaults: suite.defaults, cloudStore: cloud)
        let context = domainTestContext("group-a")
        store.activate(context: context)
        let old = Task { await store.syncFromCloudResult(context: context) }
        try await waitForGoals { cloud.yearlyRequests.count == 1 }
        store.invalidateRefreshSession()
        cloud.finishYearly([2026: 99])
        let result = await old.value
        #expect(result == .superseded)
        #expect(store.goalsByYear.isEmpty)
        #expect(cloud.customRequests.isEmpty)
        #expect(store.syncCount == 0)
        #expect(suite.defaults.data(forKey: store.yearlyGoalsStorageKey(for: "group-a")) == nil)
    }

    @Test func missingUuidRoutingBlocksBothGoalsReads() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "GoalsRefresh.routing")
        let cloud = GoalsContextCloud()
        let store = GoalsStore(userDefaults: suite.defaults, cloudStore: cloud)
        let context = domainTestContext(UUID().uuidString)
        store.activate(context: context)
        let result = await store.syncFromCloudResult(context: context)
        if case .failed = result {} else { Issue.record("Missing UUID routing must block goals reads.") }
        #expect(cloud.yearlyRequests.isEmpty && cloud.customRequests.isEmpty)
    }
}

@MainActor
private final class FailingGoalsRead: GoalsCloudSyncing {
    func fetchGoals(forGroupId groupId: String?) async throws -> [Int: Int] { throw DomainReadTestError.offline }
    func saveGoal(year: Int, target: Int, groupId: String?) async throws {}
    func fetchCustomGoals(forGroupId groupId: String?) async throws -> ViewingCustomGoalsPayload {
        throw DomainReadTestError.offline
    }
    func saveCustomGoals(_ payload: ViewingCustomGoalsPayload, groupId: String?) async throws {}
}
