#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportAccessTests {
    private let suite: TestUserDefaultsSuite
    private let reader: GroupDiscoveryTestReader
    private let groups: CloudKitGroupStore

    init() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation)
        try #require(!runtime.allowsLiveServices)
        let suite = try TestUserDefaultsSuite()
        let reader = GroupDiscoveryTestReader()
        self.suite = suite
        self.reader = reader
        groups = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: NotificationCenter())
    }

    private func check(_ groupID: String?) -> Result<GroupDiscoveryTicket?, CollectionExportFailure> {
        CollectionExportAccess.check(groupID: groupID, groups: groups)
    }

    @Test func onlyLocalNilNeedsNoDiscovery() {
        #expect(check(nil) == .success(nil))
        #expect(check("") == .failure(.invalidGroup))
        #expect(check(" club ") == .failure(.invalidGroup))
        #expect(check("default") == .failure(.unverifiedGroup))
        #expect(CollectionExportAccess.check(groupID: "default", groups: nil) == .failure(.unverifiedGroup))
        #expect(reader.accountsEntered.value == 0)
    }

    @Test(arguments: [GroupDiscoveryAccount.noAccount, .restricted, .couldNotDetermine, .temporarilyUnavailable])
    func unavailableAccountAlsoBlocksLegacyGroups(account: GroupDiscoveryAccount) async {
        reader.account = account
        let result = await groups.refresh()
        #expect(result.phase == .failed)
        #expect(check(GroupDiscoveryTestFixtures.context().id) == .failure(.accountUnavailable))
        #expect(check("legacy-club") == .failure(.accountUnavailable))
        #expect(reader.requestedScopes.isEmpty)
    }

    @Test func completeDiscoveryOnlyAdmitsGenuinePublicLegacyGroups() async {
        let uuid = GroupDiscoveryTestFixtures.context().id
        let legacy = GroupDiscoveryTestFixtures.context(id: "legacy-club")
        reader.sharedFailure = GroupDiscoveryTestFixtures.temporary
        let partial = await groups.refresh()
        #expect(partial.phase == .partial)
        #expect(check(legacy.id) == .failure(.unverifiedGroup))
        #expect(check(uuid) == .failure(.unverifiedGroup))

        reader.sharedFailure = nil
        let complete = await groups.refresh()
        #expect(complete.isConfirmedEmpty)
        #expect(check(legacy.id) == .success(complete.ticket))
        #expect(check(uuid) == .failure(.unverifiedGroup))

        // A missing root can leave both scopes complete despite the target-specific failure.
        reader.add(legacy)
        reader.rootFailures[legacy.zoneName] = GroupDiscoveryTestFixtures.missing
        let missing = await groups.refresh()
        #expect(missing.phase == .loaded)
        #expect(check(legacy.id) == .failure(.accessDenied))
        #expect(check("another-legacy-club") == .success(missing.ticket))
    }

    @Test func undecodableRouteIsNotProofOfAPublicGroup() async {
        let id = "legacy-damaged"
        let damaged = [id: Data([0xFF])]
        GroupContextStore.saveDict(damaged, defaults: suite.defaults)
        let result = await groups.refresh()
        #expect(result.isConfirmedEmpty)
        #expect(check(id) == .failure(.conflictingRoutes))
        #expect(GroupContextStore.loadDict(defaults: suite.defaults) == damaged)
    }

    @Test func oneVerifiedPrivateTargetSurvivesOnlyUnrelatedFailures() async {
        let target = GroupDiscoveryTestFixtures.context()
        reader.add(target)
        reader.sharedFailure = GroupDiscoveryTestFixtures.temporary
        let partial = await groups.refresh()
        #expect(partial.phase == .partial)
        #expect(check(target.id) == .success(partial.ticket))

        reader.sharedFailure = nil
        reader.rootFailures[target.zoneName] = GroupDiscoveryTestFixtures.temporary
        let offline = await groups.refresh()
        #expect(offline.availability(for: target.id) == .lastKnown)
        #expect(check(target.id) == .failure(.lastKnown))
        reader.rootFailures[target.zoneName] = GroupDiscoveryTestFixtures.denied
        let revoked = await groups.refresh()
        #expect(revoked.availability(for: target.id) == .unavailable)
        #expect(check(target.id) == .failure(.accessDenied))
    }

    @Test func equivalentUUIDsAcrossScopesCannotChooseTheFirstRoute() async {
        let target = GroupDiscoveryTestFixtures.context(id: "AAAAAAAA-1111-4111-8111-111111111111")
        let duplicate = GroupDiscoveryTestFixtures.context(id: target.id.lowercased(), scope: .shared)
        reader.add(target)
        reader.add(duplicate)
        let result = await groups.refresh()
        #expect(result.owned.verifiedContexts == [target])
        #expect(result.shared.verifiedContexts == [duplicate])
        #expect(check(target.id) == .failure(.conflictingRoutes))
        #expect(check(duplicate.id) == .failure(.conflictingRoutes))
    }

    @Test func duplicateInvalidAndMismatchedRoutesBlockAnOtherwiseVerifiedEntry() async {
        let target = GroupDiscoveryTestFixtures.context()
        reader.add(target)
        let result = await groups.refresh()
        #expect(check(target.id) == .success(result.ticket))
        groups.discovery.phase = .loading
        #expect(check(target.id) == .failure(.unverifiedGroup))
        groups.discovery = result
        groups.discovery.shared.rootProblems[target.id] = GroupDiscoveryTestFixtures.temporary
        #expect(check(target.id) == .failure(.conflictingRoutes))
        groups.discovery.shared.rootProblems[target.id] = GroupDiscoveryTestFixtures.denied
        #expect(check(target.id) == .failure(.accessDenied))
        groups.discovery = result
        let competing = GroupDiscoveryTestFixtures.context(id: target.id, scope: .shared)
        groups.discovery.shared.entries = [GroupDiscoveryEntry(context: competing, availability: .verified)]
        #expect(check(target.id) == .failure(.conflictingRoutes))
        groups.discovery = result
        var invalid = target
        invalid.zoneName = "invalid"
        groups.discovery.owned.entries = [GroupDiscoveryEntry(context: invalid, availability: .verified)]
        #expect(check(target.id) == .failure(.conflictingRoutes))
        var mismatch = target
        mismatch.ownerName = "another-owner"
        groups.discovery.owned.entries = [GroupDiscoveryEntry(context: mismatch, availability: .verified)]
        #expect(check(target.id) == .failure(.conflictingRoutes))
    }
}
#endif
