import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct GroupDiscoveryResultTests {
    @Test func initialAndLoadingStatesAreNotAnAuthoritativeEmptyInventory() async throws {
        let suite = try TestUserDefaultsSuite(), reader = GroupDiscoveryTestReader()
        let gate = SnapshotBuildTestGate()
        reader.beforeAccount = { await gate.wait() }
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults)
        #expect(store.discovery.phase == .notLoaded)
        #expect(!store.discovery.isConfirmedEmpty)
        let work = Task { await store.refresh() }
        defer { gate.release() }
        try await reader.accountsEntered.wait()
        #expect(store.discovery.phase == .loading)
        #expect(!store.discovery.isConfirmedEmpty)
        gate.release()
        let result = await work.value
        #expect(result.phase == .loaded && result.isCurrent)
        #expect(result.isConfirmedEmpty)
        #expect(result.owned.isComplete && result.shared.isComplete)
        #expect(reader.requestedScopes == [.private, .shared])
        #expect(store.discovery == result)
    }

    @Test func cachedGroupIsLastKnownOfflineAndBecomesVerifiedAfterRetry() async throws {
        let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
        let reader = GroupDiscoveryTestReader(), context = GroupDiscoveryTestFixtures.context()
        GroupDiscoveryTestFixtures.cache(context, in: suite.defaults, center: center)
        reader.ownedFailure = GroupDiscoveryTestFixtures.temporary
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
        #expect(store.discovery.entry(for: context.id)?.availability == .lastKnown)
        #expect(!store.canUseCloudActions(for: context))

        let offline = await store.refresh()
        #expect(offline.entry(for: context.id)?.availability == .lastKnown)
        #expect(!offline.isConfirmedEmpty && !offline.owned.isComplete)
        #expect(offline.problems.contains(GroupDiscoveryTestFixtures.temporary))
        #expect(GroupContextStore.context(forGroupId: context.id, defaults: suite.defaults) == context)
        #expect(!store.canUseCloudActions(for: context))

        reader.ownedFailure = nil
        reader.add(context)
        let recovered = await store.refresh()
        #expect(recovered.phase == .loaded && recovered.isCurrent)
        #expect(recovered.entry(for: context.id)?.availability == .verified)
        #expect(recovered.problems.isEmpty)
        #expect(store.canUseCloudActions(for: context))
    }

    @Test func eachScopeKeepsItsSuccessWhenTheOtherScopeFails() async throws {
        for successfulScope in [GroupScope.private, .shared] {
            let suite = try TestUserDefaultsSuite(), reader = GroupDiscoveryTestReader()
            let context = GroupDiscoveryTestFixtures.context(scope: successfulScope)
            reader.add(context)
            if successfulScope == .private { reader.sharedFailure = GroupDiscoveryTestFixtures.temporary }
            else { reader.ownedFailure = GroupDiscoveryTestFixtures.temporary }
            let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults)
            let result = await store.refresh()
            let success = successfulScope == .private ? result.owned : result.shared
            let failed = successfulScope == .private ? result.shared : result.owned
            #expect(result.phase == .partial)
            #expect(success.isComplete && !failed.isComplete)
            #expect(success.verifiedContexts == [context])
            #expect(failed.problems == [GroupDiscoveryTestFixtures.temporary])
            #expect(result.entry(for: context.id)?.availability == .verified)
            #expect(store.canUseCloudActions(for: context))
            #expect(GroupContextStore.context(forGroupId: context.id, defaults: suite.defaults) == context)
            #expect(!result.isConfirmedEmpty)
        }
    }

    @Test func oneTransientRootDoesNotHideAnotherVerifiedRootOrClaimCompleteness() async throws {
        let suite = try TestUserDefaultsSuite(), reader = GroupDiscoveryTestReader(), center = NotificationCenter()
        let first = GroupDiscoveryTestFixtures.context()
        let second = GroupDiscoveryTestFixtures.context(id: "22222222-2222-4222-8222-222222222222")
        reader.add(first)
        reader.add(second)
        GroupDiscoveryTestFixtures.cache(second, in: suite.defaults, center: center)
        reader.rootFailures[second.zoneName] = GroupDiscoveryTestFixtures.temporary
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
        let result = await store.refresh()
        #expect(result.phase == .partial && !result.owned.isComplete)
        #expect(result.owned.verifiedContexts == [first])
        #expect(result.entry(for: second.id)?.availability == .lastKnown)
        #expect(result.owned.problems == [GroupDiscoveryTestFixtures.temporary])
        #expect(!result.isConfirmedEmpty)
        #expect(store.canUseCloudActions(for: first))
        #expect(!store.canUseCloudActions(for: second))
        #expect(reader.requestedRoots.map(\.zoneName) == [first.zoneName, second.zoneName])
    }

    @Test func cachedContextCannotAuthorizeChangedRoutingEvenAfterSuccessfulDiscovery() async throws {
        let suite = try TestUserDefaultsSuite(), reader = GroupDiscoveryTestReader()
        let context = GroupDiscoveryTestFixtures.context()
        reader.add(context)
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults)
        _ = await store.refresh()
        var differentRouting = context
        differentRouting.ownerName = "different-owner"
        #expect(store.canUseCloudActions(for: context))
        #expect(!store.canUseCloudActions(for: differentRouting))
    }

    @Test func malformedCacheAndUnrelatedZonesNeverBecomeCloudGroups() async throws {
        let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
        let reader = GroupDiscoveryTestReader()
        var malformed = GroupDiscoveryTestFixtures.context()
        malformed.zoneName = "invalid-zone"
        GroupDiscoveryTestFixtures.cache(malformed, in: suite.defaults, center: center)
        reader.ownedZones = [
            GroupDiscoveryZone(zoneName: "other.application.zone", ownerName: "owner"),
            GroupDiscoveryZone(zoneName: "group.", ownerName: "owner"),
            GroupDiscoveryZone(zoneName: "group.other", ownerName: "")
        ]
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
        #expect(store.discovery.entries.isEmpty)
        let result = await store.refresh()
        #expect(result.isConfirmedEmpty && reader.requestedRoots.isEmpty)
        #expect(!store.canUseCloudActions(for: malformed))
        #expect(GroupContextStore.context(forGroupId: malformed.id, defaults: suite.defaults) == malformed)
    }

    @Test func existingNonUUIDZoneAndRootAddressingRemainsSupported() async throws {
        let suite = try TestUserDefaultsSuite(), reader = GroupDiscoveryTestReader()
        let context = GroupDiscoveryTestFixtures.context(id: "legacy-filmclub")
        reader.add(context)
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults)
        let result = await store.refresh()
        #expect(result.entry(for: context.id)?.availability == .verified)
        #expect(result.entry(for: context.id)?.context == context)
        #expect(reader.requestedRoots == [GroupDiscoveryZone(zoneName: "group.legacy-filmclub", ownerName: "owner")])
        #expect(store.canUseCloudActions(for: context))
    }

    @Test func authoritativeEmptyInventoryPreservesAnUnavailableCachedRowForExplanation() async throws {
        let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
        let reader = GroupDiscoveryTestReader(), context = GroupDiscoveryTestFixtures.context()
        GroupDiscoveryTestFixtures.cache(context, in: suite.defaults, center: center)
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
        let result = await store.refresh()
        #expect(result.phase == .loaded && result.isConfirmedEmpty)
        #expect(result.entries.count == 1)
        #expect(result.entry(for: context.id)?.availability == .unavailable)
        #expect(result.entry(for: context.id)?.problem?.kind == .missing)
        #expect(store.ownedGroups == [context])
        #expect(GroupContextStore.context(forGroupId: context.id, defaults: suite.defaults) == context)
        #expect(!store.canUseCloudActions(for: context))
    }

    @Test func availabilityOfAnUnseenTargetIsConclusiveOnlyAfterBothScopesComplete() async throws {
        let suite = try TestUserDefaultsSuite(), reader = GroupDiscoveryTestReader()
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults)
        let unknownID = "33333333-3333-4333-8333-333333333333"
        #expect(store.discovery.availability(for: unknownID) == nil)
        let complete = await store.refresh()
        #expect(complete.availability(for: unknownID) == .unavailable)
        reader.sharedFailure = GroupDiscoveryTestFixtures.temporary
        let partial = await store.refresh()
        #expect(partial.phase == .partial && !partial.isConfirmedEmpty)
        #expect(partial.availability(for: unknownID) == nil)
    }
}
