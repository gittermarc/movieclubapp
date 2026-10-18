import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct UserStoreCoordinatedRefreshTests {
    @Test func successfulMatchingLegacyReadCanSatisfyTheAppCaller() async throws {
        let resources = DataSafetyResources(component: "member-read-reuse")
        let reader = MemberReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let store = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults,
                              memberReader: reader)
        let context = domainTestContext("group-a")
        store.activate(context: context)
        let early = Task { await store.refreshFromCloud(force: true) }
        try await reader.entered.wait()
        let called = TestEventCounter()
        let app = Task { called.increment(); return await store.refreshFromCloudResult(context: context) }
        try await called.wait()
        reader.finish(.success([]))
        await early.value
        let result = await app.value
        #expect(result == .succeeded)
        #expect(reader.requests.count == 1)
    }

    @Test func simultaneousAppRequestsJoinTheActualReadAndKeepSelectedProfile() async throws {
        let resources = DataSafetyResources(component: "member-read-join")
        let reader = MemberReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let profile = User(id: UUID(), name: "Marc")
        resources.defaults.set("group-a", forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        resources.persistence.saveUsers([profile], groupId: "group-a")
        resources.persistence.flushPendingWritesForTesting()
        let store = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults,
                              automaticallyLoadInitialCloudData: false, memberReader: reader)
        let context = domainTestContext("group-a")
        store.activate(context: context)
        let first = Task { await store.refreshFromCloudResult(context: context) }
        try await reader.entered.wait()
        let called = TestEventCounter()
        var secondReturned = false
        let second = Task {
            called.increment()
            let result = await store.refreshFromCloudResult(context: context)
            secondReturned = true
            return result
        }
        try await called.wait()
        #expect(!secondReturned)
        reader.finish(.success([.init(id: profile.id, name: profile.name)]))
        let a = await first.value, b = await second.value
        #expect(a == .succeeded && b == .succeeded)
        #expect(reader.requests == ["group-a"])
        #expect(reader.maximumActive == 1)
        reader.immediateMembers = []
        let recent = await store.refreshFromCloudResult(context: context, force: false)
        #expect(recent == .succeeded)
        #expect(reader.requests == ["group-a"])
        #expect(store.selectedUser?.id == profile.id)
        let activation = store.groupActivationID
        store.loadUsers(forGroupId: "group-a", refresh: false)
        #expect(store.groupActivationID == activation)
        #expect(store.selectedUser?.id == profile.id)
    }

    @Test func failedLegacyReadIsFollowedByOneSharedRequiredAppRead() async throws {
        let resources = DataSafetyResources(component: "member-read-followup")
        let reader = MemberReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let store = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults,
                              automaticallyLoadInitialCloudData: false, memberReader: reader)
        let context = domainTestContext("group-a")
        store.activate(context: context)
        let early = Task { await store.refreshFromCloud(force: true) }
        try await reader.entered.wait()
        let called = TestEventCounter()
        let a = Task { called.increment(); return await store.refreshFromCloudResult(context: context) }
        let b = Task { called.increment(); return await store.refreshFromCloudResult(context: context) }
        try await called.wait(for: 2)
        reader.finish(.failure(DomainReadTestError.offline))
        try await reader.entered.wait(for: 2)
        #expect(reader.maximumActive == 1)
        #expect(store.isRefreshingFromCloud)
        reader.finish(.success([]), at: 1)
        await early.value
        let resultA = await a.value, resultB = await b.value
        #expect(resultA == .succeeded && resultB == .succeeded)
        #expect(reader.requests.count == 2)
        #expect(store.lastCloudSyncErrorMessage == nil)
    }

    @Test func lateFailureAfterAccountInvalidationDoesNotPublishOrThrottleRetry() async throws {
        let resources = DataSafetyResources(component: "member-read-account")
        let reader = MemberReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let store = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults,
                              memberReader: reader)
        let context = domainTestContext("group-a")
        store.activate(context: context)
        let old = Task { await store.refreshFromCloudResult(context: context) }
        try await reader.entered.wait()
        store.invalidateRefreshSession()
        reader.finish(.failure(DomainReadTestError.offline))
        let oldResult = await old.value
        #expect(oldResult == .superseded)
        #expect(store.lastCloudSyncErrorMessage == nil)
        let retry = Task { await store.refreshFromCloudResult(context: context, force: false) }
        try await reader.entered.wait(for: 2)
        reader.finish(.success([]), at: 1)
        let newResult = await retry.value
        #expect(newResult == .succeeded)
        #expect(reader.requests.count == 2)
    }

    @Test func lateMembersCannotReplaceReactivatedGroupOrItsProfile() async throws {
        let resources = DataSafetyResources(component: "member-read-aba")
        let reader = MemberReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let original = User(id: UUID(), name: "Marc")
        resources.persistence.saveUsers([original], groupId: "group-a")
        resources.persistence.flushPendingWritesForTesting()
        let store = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults,
                              memberReader: reader)
        let firstA = domainTestContext("group-a")
        store.activate(context: firstA)
        let old = Task { await store.refreshFromCloudResult(context: firstA) }
        try await reader.entered.wait()
        store.activate(context: domainTestContext("group-b"))
        store.activate(context: domainTestContext("group-a"))
        reader.finish(.success([.init(id: UUID(), name: "Verspätet")]))
        let result = await old.value
        #expect(result == .superseded)
        #expect(store.users.map(\.id) == [original.id])
        #expect(store.selectedUser?.id == original.id)
    }
}
