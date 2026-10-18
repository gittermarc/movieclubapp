import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct DomainRefreshDelegationTests {
    @Test func memberLegacyReadAwaitsAppOwnerWithoutStartingAnotherReader() async throws {
        let resources = DataSafetyResources(component: "member-app-delegate")
        let reader = MemberReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let store = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults,
                              memberReader: reader)
        let context = domainTestContext("group-a")
        store.activate(context: context)
        let entered = TestEventCounter(), completion = CloudRefreshCompletion()
        defer { completion.finish() }
        var returned = false
        store.performAppRefresh = { received, force in
            #expect(received == context && force)
            entered.increment()
            _ = await completion.wait()
        }
        let refresh = Task { await store.refreshFromCloud(force: true); returned = true }
        try await entered.wait()
        #expect(!returned && reader.requests.isEmpty)
        completion.finish()
        await refresh.value
        #expect(returned && reader.requests.isEmpty)
    }

    @Test func movieNightLegacyReadAwaitsAppOwnerWithoutStartingAnotherReader() async throws {
        let resources = DataSafetyResources(component: "night-app-delegate")
        let reader = MovieNightReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let store = MovieNightStore(
            useCloud: false, persistence: MovieNightLocalPersistence(baseDirectory: resources.rootURL),
            defaults: resources.defaults, cloudReader: reader
        )
        let context = domainTestContext("group-a")
        store.activate(context: context)
        let entered = TestEventCounter(), completion = CloudRefreshCompletion()
        defer { completion.finish() }
        var returned = false
        store.performAppRefresh = { received, force in
            #expect(received == context && force)
            entered.increment()
            _ = await completion.wait()
        }
        let refresh = Task { await store.refreshFromCloud(groupId: "group-a", force: true); returned = true }
        try await entered.wait()
        #expect(!returned && reader.snapshotRequests.isEmpty)
        completion.finish()
        await refresh.value
        #expect(returned && reader.snapshotRequests.isEmpty)
        await store.flushPendingPersistence()
    }

    @Test func goalsLegacyReadAwaitsAppOwnerWithoutStartingAnotherReader() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "goals-app-delegate")
        let reader = GoalsContextCloud()
        let store = GoalsStore(userDefaults: suite.defaults, cloudStore: reader)
        let context = domainTestContext("group-a")
        store.activate(context: context)
        let entered = TestEventCounter(), completion = CloudRefreshCompletion()
        defer { completion.finish() }
        var returned = false
        store.performAppRefresh = { received, force in
            #expect(received == context && !force)
            entered.increment()
            _ = await completion.wait()
        }
        let refresh = Task { await store.syncFromCloud(context: context); returned = true }
        try await entered.wait()
        #expect(!returned && reader.yearlyRequests.isEmpty)
        completion.finish()
        await refresh.value
        #expect(returned && reader.yearlyRequests.isEmpty)
    }
}
