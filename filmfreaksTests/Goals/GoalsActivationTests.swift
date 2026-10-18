import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct GoalsActivationTests {
    @Test func delayedYearlyResultCannotPublishOrPersistAfterSwitch() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "GoalsActivation.yearly")
        let cloud = GoalsContextCloud()
        cloud.holdYearly = true
        defer { cloud.releaseAll() }
        let store = GoalsStore(userDefaults: suite.defaults, cloudStore: cloud)
        let a = goalsTestContext("a")
        let b = goalsTestContext("b")
        suite.defaults.set(try JSONEncoder().encode([2026: 22]), forKey: store.yearlyGoalsStorageKey(for: "b"))
        store.activate(context: a)
        let task = Task { await store.syncFromCloud(context: a) }
        try await waitForGoals { cloud.yearlyRequests.count == 1 }
        store.activate(context: b)
        cloud.finishYearly([2026: 99])
        await task.value
        #expect(store.goalsByYear == [2026: 22])
        #expect(cloud.customRequests.isEmpty)
        #expect(store.syncCount == 0)
        #expect(suite.defaults.data(forKey: store.yearlyGoalsStorageKey(for: "a")) == nil)
        let data = try #require(suite.defaults.data(forKey: store.yearlyGoalsStorageKey(for: "b")))
        #expect(try JSONDecoder().decode([Int: Int].self, from: data) == [2026: 22])
    }

    @Test func delayedCustomResultIsDiscardedAfterAToBToA() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "GoalsActivation.custom")
        let cloud = GoalsContextCloud()
        cloud.holdCustom = true
        defer { cloud.releaseAll() }
        let store = GoalsStore(userDefaults: suite.defaults, cloudStore: cloud)
        let a = goalsTestContext("a")
        let original = goalsTestGoal(1980)
        suite.defaults.set(try JSONEncoder().encode(ViewingCustomGoalsPayload(goals: [original])),
                           forKey: store.customGoalsStorageKey(for: "a"))
        store.activate(context: a)
        let task = Task { await store.syncFromCloud(context: a) }
        try await waitForGoals { cloud.customRequests.count == 1 }
        store.activate(context: goalsTestContext("b"))
        store.activate(context: goalsTestContext("a"))
        cloud.finishCustom(ViewingCustomGoalsPayload(goals: [goalsTestGoal(1990)]))
        await task.value
        #expect(store.customGoals == [original])
        #expect(store.goalsByYear.isEmpty)
        #expect(suite.defaults.data(forKey: store.yearlyGoalsStorageKey(for: "a")) == nil)
        let data = try #require(suite.defaults.data(forKey: store.customGoalsStorageKey(for: "a")))
        #expect(try JSONDecoder().decode(ViewingCustomGoalsPayload.self, from: data).goals == [original])
    }

    @Test func repeatedRefreshRequestsShareOneInFlightFetch() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "GoalsActivation.coalesce")
        let cloud = GoalsContextCloud()
        cloud.holdYearly = true
        defer { cloud.releaseAll() }
        let store = GoalsStore(userDefaults: suite.defaults, cloudStore: cloud)
        let context = goalsTestContext("a")
        store.activate(context: context)
        let first = Task { await store.syncFromCloud(context: context) }
        try await waitForGoals { cloud.yearlyRequests.count == 1 }
        let second = Task { await store.syncFromCloud(context: context) }
        for _ in 0..<10 { await Task.yield() }
        #expect(cloud.yearlyRequests.count == 1)
        #expect(store.syncCount == 1)
        cloud.finishYearly([2026: 18])
        await first.value
        await second.value
        #expect(cloud.customRequests.count == 1)
        #expect(store.goalsByYear == [2026: 18])
        #expect(store.syncCount == 0)
    }

    @Test func saveUsesCapturedPayloadAndLateCompletionCannotClearNewSync() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "GoalsActivation.save")
        let cloud = GoalsContextCloud()
        cloud.holdSaves = true
        defer { cloud.releaseAll() }
        let store = GoalsStore(userDefaults: suite.defaults, cloudStore: cloud)
        let a = goalsTestContext("a")
        let b = goalsTestContext("b")
        let first = goalsTestGoal(1980)
        let second = goalsTestGoal(1990)
        store.activate(context: a)
        store.upsertCustomGoal(first, context: a)
        try await waitForGoals { cloud.saves.count == 1 }
        store.activate(context: b)
        store.upsertCustomGoal(second, context: b)
        try await waitForGoals { cloud.saves.count == 2 }
        cloud.finishSave(at: 0)
        for _ in 0..<10 { await Task.yield() }
        #expect(store.syncCount == 1)
        #expect(store.customGoals == [second])
        #expect(cloud.saves[0].groupId == "a")
        #expect(cloud.saves[0].payload.goals == [first])
        #expect(cloud.saves[1].groupId == "b")
        #expect(cloud.saves[1].payload.goals == [second])
        cloud.finishSave(at: 1)
        try await waitForGoals { store.syncCount == 0 }
    }

    @Test func staleEditorActionsRemainInvalidAfterReturningToSameGroup() throws {
        let suite = try TestUserDefaultsSuite(prefix: "GoalsActivation.editor")
        let cloud = GoalsContextCloud()
        let store = GoalsStore(userDefaults: suite.defaults, cloudStore: cloud)
        let old = goalsTestContext("a")
        let original = goalsTestGoal(1980)
        store.activate(context: old)
        store.upsertCustomGoal(original, context: old)
        store.activate(context: goalsTestContext("b"))
        store.activate(context: goalsTestContext("a"))
        store.upsertCustomGoal(goalsTestGoal(1990), context: old)
        store.deleteCustomGoal(original, context: old)
        store.setYearlyTarget(99, selectedYear: 2026, context: old)
        #expect(store.customGoals == [original])
        #expect(store.goalsByYear.isEmpty)
    }

    @Test func acceptedSaveScheduledBeforeSwitchKeepsOriginalPayloadAndGroup() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "GoalsActivation.scheduledSave")
        let cloud = GoalsContextCloud()
        let store = GoalsStore(userDefaults: suite.defaults, cloudStore: cloud)
        let a = goalsTestContext("a")
        let goal = goalsTestGoal(1980)
        store.activate(context: a)
        store.upsertCustomGoal(goal, context: a)
        // Switch synchronously, before the child Task gets its first turn.
        store.activate(context: goalsTestContext("b"))
        try await waitForGoals { cloud.saves.count == 1 }
        #expect(cloud.saves[0].groupId == "a")
        #expect(cloud.saves[0].payload.goals == [goal])
        #expect(store.customGoals.isEmpty)
        #expect(store.syncCount == 0)
        #expect(suite.defaults.data(forKey: store.customGoalsStorageKey(for: "b")) == nil)
    }

    @Test func acceptedCustomWritesAreOrderedPerGroupAcrossReactivation() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "GoalsActivation.writeOrder")
        let cloud = GoalsContextCloud()
        cloud.holdSaves = true
        defer { cloud.releaseAll() }
        let store = GoalsStore(userDefaults: suite.defaults, cloudStore: cloud)
        let a = goalsTestContext("a")
        let goal = goalsTestGoal(1980)
        store.activate(context: a)
        store.upsertCustomGoal(goal, context: a)
        try await waitForGoals { cloud.saves.count == 1 }
        store.activate(context: goalsTestContext("b"))
        let newA = goalsTestContext("a")
        store.activate(context: newA)
        var changed = goal
        changed.target = 25
        store.upsertCustomGoal(changed, context: newA)
        for _ in 0..<10 { await Task.yield() }
        #expect(cloud.saves.count == 1)
        cloud.finishSave(at: 0)
        try await waitForGoals { cloud.saves.count == 2 }
        #expect(cloud.saves[1].groupId == "a")
        #expect(cloud.saves[1].payload.goals == [changed])
        cloud.finishSave(at: 1)
        try await waitForGoals { store.syncCount == 0 }
        #expect(store.customGoals == [changed])
    }

    @Test func contextProviderRejectsCompletionBeforeViewActivationCallback() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "GoalsActivation.provider")
        let cloud = GoalsContextCloud()
        cloud.holdYearly = true
        defer { cloud.releaseAll() }
        let a = goalsTestContext("a")
        var current = a
        let store = GoalsStore(userDefaults: suite.defaults, cloudStore: cloud, contextProvider: { current })
        store.activate(context: a)
        let task = Task { await store.syncFromCloud(context: a) }
        try await waitForGoals { cloud.yearlyRequests.count == 1 }
        current = goalsTestContext("b")
        cloud.finishYearly([2026: 99])
        await task.value
        #expect(store.goalsByYear.isEmpty)
        #expect(!store.isCurrent(a))
        #expect(suite.defaults.data(forKey: store.yearlyGoalsStorageKey(for: "a")) == nil)
        #expect(suite.defaults.data(forKey: store.yearlyGoalsStorageKey(for: "b")) == nil)
    }

    @Test func reactivatedGroupFetchCannotUndoAcceptedPendingWrite() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "GoalsActivation.pendingRefresh")
        let cloud = GoalsContextCloud()
        cloud.holdSaves = true
        cloud.holdYearly = true
        defer { cloud.releaseAll() }
        let store = GoalsStore(userDefaults: suite.defaults, cloudStore: cloud)
        let a = goalsTestContext("a")
        let goal = goalsTestGoal(1980)
        store.activate(context: a)
        store.upsertCustomGoal(goal, context: a)
        try await waitForGoals { cloud.saves.count == 1 }
        store.activate(context: goalsTestContext("b"))
        let newA = goalsTestContext("a")
        store.activate(context: newA)
        let refresh = Task { await store.syncFromCloud(context: newA) }
        try await waitForGoals { cloud.yearlyRequests.count == 1 }
        // The pending-at-start gate must survive an ACK before the old fetch returns.
        cloud.finishSave(at: 0)
        try await waitForGoals { !store.hasPendingCustomWrites(groupId: "a") }
        cloud.finishYearly([:])
        await refresh.value
        #expect(store.customGoals == [goal])
        let data = try #require(suite.defaults.data(forKey: store.customGoalsStorageKey(for: "a")))
        #expect(try JSONDecoder().decode(ViewingCustomGoalsPayload.self, from: data).goals == [goal])
    }

    @Test func fetchStartedBeforeLocalEditPreservesAcceptedValue() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "GoalsActivation.edit")
        let cloud = GoalsContextCloud()
        cloud.holdYearly = true
        defer { cloud.releaseAll() }
        let store = GoalsStore(userDefaults: suite.defaults, cloudStore: cloud)
        let context = goalsTestContext("a")
        store.activate(context: context)
        let task = Task { await store.syncFromCloud(context: context) }
        try await waitForGoals { cloud.yearlyRequests.count == 1 }
        store.setYearlyTarget(31, selectedYear: 2026, context: context)
        let goal = goalsTestGoal(1980)
        store.upsertCustomGoal(goal, context: context)
        cloud.finishYearly([2026: 5])
        await task.value
        #expect(store.goalsByYear == [2026: 31])
        #expect(store.customGoals == [goal])
    }
}
