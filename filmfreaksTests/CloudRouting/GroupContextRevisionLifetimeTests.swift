import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct GroupContextRevisionLifetimeTests {
    @Test func anotherDefaultsWrapperForTheSameSuiteInvalidatesATicketAfterAToBToA() throws {
        let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
        let anotherWrapper = try #require(UserDefaults(suiteName: suite.suiteName))
        let original = GroupDiscoveryTestFixtures.context(), reader = GroupDiscoveryTestReader()
        GroupDiscoveryTestFixtures.cache(original, in: suite.defaults, center: center)
        // The store retains its original defaults wrapper throughout all mutations.
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
        let ticket = store.discoveryTicket
        GroupDiscoveryTestFixtures.cache(original, in: anotherWrapper, center: center)
        #expect(store.isCurrent(ticket))
        var changed = original
        changed.name = "Vorübergehend anderer Name"
        GroupDiscoveryTestFixtures.cache(changed, in: anotherWrapper, center: center)
        GroupDiscoveryTestFixtures.cache(original, in: anotherWrapper, center: center)
        // No first-wrapper revision read occurs between the two changes above.
        #expect(GroupContextStore.context(forGroupId: original.id, defaults: suite.defaults) == original)
        #expect(!store.isCurrent(ticket))
        #expect(store.discoveryTicket.contextRevision != ticket.contextRevision)
    }

    @Test func anotherDefaultsWrapperCannotReviveAnOldReadAfterRemovalAndReinsertion() async throws {
        let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
        let anotherWrapper = try #require(UserDefaults(suiteName: suite.suiteName))
        let original = GroupDiscoveryTestFixtures.context(), reader = GroupDiscoveryTestReader()
        let gate = SnapshotBuildTestGate()
        GroupDiscoveryTestFixtures.cache(original, in: suite.defaults, center: center)
        reader.add(original)
        reader.beforeRoot = { _, _ in await gate.wait() }
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
        let work = Task { await store.refresh() }
        defer { gate.release() }
        try await reader.rootsEntered.wait()
        let readingTicket = store.discoveryTicket
        GroupContextStore.remove(groupId: original.id, defaults: anotherWrapper, notificationCenter: center)
        GroupDiscoveryTestFixtures.cache(original, in: anotherWrapper, center: center)
        #expect(GroupContextStore.context(forGroupId: original.id, defaults: suite.defaults) == original)
        // Synchronous invalidation is required before queued removal notifications run.
        #expect(!store.isCurrent(readingTicket))
        gate.release()
        let result = await work.value
        #expect(!result.isCurrent)
        #expect(!store.canUseCloudActions(for: original))
        #expect(GroupContextStore.context(forGroupId: original.id, defaults: suite.defaults) == original)
    }
}
