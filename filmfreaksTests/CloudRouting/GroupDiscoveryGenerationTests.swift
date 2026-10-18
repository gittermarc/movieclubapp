import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct GroupDiscoveryGenerationTests {
    @Test func supersededRefreshReturnsAnExplicitStaleResultWithoutPublishingOrPersistingIt() async throws {
        let suite = try TestUserDefaultsSuite(), reader = GroupDiscoveryTestReader()
        let gate = SnapshotBuildTestGate(), oldContext = GroupDiscoveryTestFixtures.context(name: "Alter Name")
        reader.add(oldContext)
        reader.beforeRoot = { [weak reader] _, _ in
            if reader?.requestedRoots.count == 1 { await gate.wait() }
        }
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults)
        let first = Task { await store.refresh() }
        defer { gate.release() }
        try await reader.rootsEntered.wait()
        var newContext = oldContext
        newContext.name = "Aktueller Name"
        reader.roots[oldContext.zoneName] = newContext
        let current = await store.refresh()
        #expect(current.isCurrent && current.entry(for: oldContext.id)?.context == newContext)
        gate.release()
        let old = await first.value
        #expect(!old.isCurrent)
        #expect(store.discovery == current)
        #expect(GroupContextStore.context(forGroupId: oldContext.id, defaults: suite.defaults) == newContext)
    }

    @Test func runtimeInvalidationRejectsLateSuccessEvenWhenTheSameAccountReturns() async throws {
        let suite = try TestUserDefaultsSuite(), reader = GroupDiscoveryTestReader()
        let gate = SnapshotBuildTestGate(), context = GroupDiscoveryTestFixtures.context()
        reader.add(context)
        reader.beforeRoot = { _, _ in await gate.wait() }
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults)
        let work = Task { await store.refresh() }
        defer { gate.release() }
        try await reader.rootsEntered.wait()
        store.invalidateDiscoverySession()
        store.invalidateDiscoverySession()
        let resetTicket = store.discovery.ticket
        gate.release()
        let stale = await work.value
        #expect(!stale.isCurrent)
        #expect(store.discovery.ticket == resetTicket)
        #expect(!store.canUseCloudActions(for: context))
        #expect(GroupContextStore.context(forGroupId: context.id, defaults: suite.defaults) == nil)
    }

    @Test func removalDuringReadCannotReinsertAContextBeforeItsNotificationIsDelivered() async throws {
        let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
        let reader = GroupDiscoveryTestReader(), gate = SnapshotBuildTestGate()
        let context = GroupDiscoveryTestFixtures.context()
        GroupDiscoveryTestFixtures.cache(context, in: suite.defaults, center: center)
        reader.add(context)
        reader.beforeRoot = { _, _ in await gate.wait() }
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
        let work = Task { await store.refresh() }
        defer { gate.release() }
        try await reader.rootsEntered.wait()
        GroupContextStore.remove(groupId: context.id, defaults: suite.defaults, notificationCenter: center)
        gate.release()
        let stale = await work.value
        #expect(!stale.isCurrent)
        #expect(GroupContextStore.context(forGroupId: context.id, defaults: suite.defaults) == nil)
        #expect(!store.canUseCloudActions(for: context))
    }

    @Test func cacheAToBToARejectsAnOldReadEvenThoughMetadataMatchesAgain() async throws {
        let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
        let reader = GroupDiscoveryTestReader(), gate = SnapshotBuildTestGate()
        let original = GroupDiscoveryTestFixtures.context()
        GroupDiscoveryTestFixtures.cache(original, in: suite.defaults, center: center)
        reader.add(original)
        reader.beforeRoot = { _, _ in await gate.wait() }
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
        let work = Task { await store.refresh() }
        defer { gate.release() }
        try await reader.rootsEntered.wait()
        var changed = original
        changed.ownerName = "new-owner"
        GroupDiscoveryTestFixtures.cache(changed, in: suite.defaults, center: center)
        GroupDiscoveryTestFixtures.cache(original, in: suite.defaults, center: center)
        gate.release()
        let stale = await work.value
        #expect(!stale.isCurrent)
        #expect(GroupContextStore.context(forGroupId: original.id, defaults: suite.defaults) == original)
        #expect(!store.canUseCloudActions(for: original))
    }

    @Test func cachedContextRevisionsTrackRealChangesAndRemainSuiteLocal() throws {
        let first = try TestUserDefaultsSuite(), second = try TestUserDefaultsSuite()
        let center = NotificationCenter(), context = GroupDiscoveryTestFixtures.context()
        let firstInitial = GroupContextStore.revision(defaults: first.defaults)
        let secondInitial = GroupContextStore.revision(defaults: second.defaults)
        GroupDiscoveryTestFixtures.cache(context, in: first.defaults, center: center)
        let inserted = GroupContextStore.revision(defaults: first.defaults)
        #expect(inserted != firstInitial)
        GroupDiscoveryTestFixtures.cache(context, in: first.defaults, center: center)
        #expect(GroupContextStore.revision(defaults: first.defaults) == inserted)
        GroupContextStore.remove(groupId: context.id, defaults: first.defaults, notificationCenter: center)
        let removed = GroupContextStore.revision(defaults: first.defaults)
        GroupDiscoveryTestFixtures.cache(context, in: first.defaults, center: center)
        #expect(GroupContextStore.revision(defaults: first.defaults) != removed)
        #expect(GroupContextStore.revision(defaults: first.defaults) != inserted)
        #expect(GroupContextStore.revision(defaults: second.defaults) == secondInitial)
    }

    @Test func anObsoleteCloudActionFailureCannotBecomeTheCurrentSessionError() async throws {
        let suite = try TestUserDefaultsSuite(), reader = GroupDiscoveryTestReader()
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults)
        let ticket = store.discoveryTicket, gate = SnapshotBuildTestGate(), entered = TestEventCounter()
        let work = Task { () -> GroupDiscoveryFailure.Kind? in
            do {
                try await store.withCurrentGroupAccess(ticket: ticket) { () async throws -> Void in
                    entered.increment()
                    await gate.wait()
                    throw GroupDiscoveryTestFixtures.temporary
                }
                Issue.record("Expected the injected operation to fail.")
                return nil
            } catch let problem as GroupDiscoveryFailure { return problem.kind }
            catch { Issue.record("Unexpected action error: \(error)"); return nil }
        }
        defer { gate.release() }
        try await entered.wait()
        store.invalidateDiscoverySession()
        gate.release()
        #expect(await work.value == .superseded)
        #expect(store.discovery.problems.isEmpty)
    }
}
