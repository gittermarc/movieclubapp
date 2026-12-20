#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportAccessValidityTests {
    private let rig: CollectionExportDurabilitySetup
    private let target: GroupContext
    private let reader: GroupDiscoveryTestReader
    private let groups: CloudKitGroupStore

    init() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation)
        try #require(!runtime.allowsLiveServices)
        let target = GroupDiscoveryTestFixtures.context(scope: .shared)
        let reader = GroupDiscoveryTestReader()
        reader.add(target)
        let fixture = try MovieRatingIntegrationFixture(groupId: target.id)
        rig = try CollectionExportDurabilitySetup(pendingSync: true, reusing: fixture)
        groups = CloudKitGroupStore(reader: reader, defaults: fixture.defaults, notificationCenter: NotificationCenter())
        self.target = target
        self.reader = reader
    }

    private func capture() -> Result<CollectionExportSource, CollectionExportFailure> {
        CollectionExportSource.capture(
            movies: rig.movies, users: rig.users, groups: groups,
            expected: rig.movies.ratingWriteContext, memberActivationID: rig.users.groupActivationID
        )
    }

    private var denial: CollectionExportFailure? {
        guard case .failure(let reason) = capture() else { return nil }
        return reason
    }

    private func current(_ source: CollectionExportSource) -> Bool {
        source.isCurrent(movies: rig.movies, users: rig.users, groups: groups)
    }

    @Test func readOnlySharedTargetUsesPublishedDiscoveryWithoutProfileOrWriteProbe() async throws {
        defer { rig.fixture.cleanup() }
        rig.fixture.cloud.handler = { _ in throw GroupDiscoveryTestFixtures.denied }
        rig.users.selectedUser = rig.users.users.first
        #expect(denial == .unverifiedGroup)
        #expect(reader.accountsEntered.value == 0)
        rig.users.selectedUser = nil
        reader.ownedFailure = GroupDiscoveryTestFixtures.temporary
        let verified = await groups.refresh()
        try #require(verified.phase == .partial)
        let routes = GroupContextStore.loadDict(defaults: rig.fixture.defaults)
        let source = try capture().get()
        let inventory = try await source.validated()
        #expect(inventory.watched.map(\.id) == [rig.fixture.movie.id])
        #expect(current(source))
        #expect(groups.discovery == verified)
        #expect(GroupContextStore.loadDict(defaults: rig.fixture.defaults) == routes)
        #expect(reader.accountsEntered.value == 1)
        #expect(reader.requestedRoots.count == 1)
        #expect(rig.fixture.cloud.sent.isEmpty)
        #expect(rig.fixture.loader.requestedGroups.isEmpty)
        #expect(rig.fixture.journal.writes.isEmpty)

        reader.rootFailures[target.zoneName] = GroupDiscoveryTestFixtures.denied
        await groups.refresh()
        #expect(denial == .accessDenied)
        #expect(!current(source))
    }

    @Test func aNewRequestAndAReplayedDiscoveryCannotReviveAnOldSource() async throws {
        defer { rig.fixture.cleanup() }
        let initial = await groups.refresh()
        let source = try capture().get()
        let next = await groups.refresh()
        #expect(next.ticket.requestID != initial.ticket.requestID)
        #expect(next.ticket.runtimeID == initial.ticket.runtimeID)
        #expect(next.ticket.contextRevision == initial.ticket.contextRevision)
        #expect(!current(source))
        let replacement = try capture().get()
        #expect(current(replacement))
        groups.discovery = initial
        #expect(denial == .staleDiscovery)
        #expect(!current(source))
        groups.discovery = next
        groups.discovery.isCurrent = false
        #expect(denial == .staleDiscovery)
        #expect(!current(replacement))
    }

    @Test func synchronousRouteRoundTripInvalidatesTheTicketBeforeNotifications() async throws {
        defer { rig.fixture.cleanup() }
        let initial = await groups.refresh()
        let source = try capture().get()
        let defaults = rig.fixture.defaults
        let center = NotificationCenter()
        var changed = target
        changed.ownerName = "another-owner"
        GroupDiscoveryTestFixtures.cache(changed, in: defaults, center: center)
        GroupDiscoveryTestFixtures.cache(target, in: defaults, center: center)
        let live = groups.discoveryTicket
        #expect(initial.ticket.requestID == live.requestID)
        #expect(initial.ticket.runtimeID == live.runtimeID)
        #expect(initial.ticket.contextRevision != live.contextRevision)
        #expect(denial == .staleDiscovery)
        #expect(!current(source))
        // Even a current snapshot with only the new revision cannot validate the older capture.
        groups.discovery.ticket = live
        let replacement = try capture().get()
        #expect(current(replacement))
        #expect(!current(source))
    }

    @Test func accountAndDomainSessionsExpireIndependentlyWithinTheSameActivation() async throws {
        defer { rig.fixture.cleanup() }
        let initial = await groups.refresh()
        let context = rig.movies.ratingWriteContext
        let memberActivation = rig.users.groupActivationID
        let beforeMovies = try capture().get()
        rig.movies.invalidateCloudRefreshRuntime()
        #expect(!current(beforeMovies))
        let beforeUsers = try capture().get()
        rig.users.invalidateRefreshSession()
        #expect(!current(beforeUsers))
        let beforeAccount = try capture().get()
        groups.discoveryRuntimeID = UUID()
        #expect(denial == .staleDiscovery)
        groups.discovery.ticket = groups.discoveryTicket
        #expect(!current(beforeAccount))
        let replacement = try capture().get()
        #expect(current(replacement))

        groups.invalidateDiscoverySession()
        reader.account = .noAccount
        await groups.refresh()
        #expect(denial == .accountUnavailable)
        reader.account = .available
        let recovered = await groups.refresh()
        #expect(recovered.ticket.runtimeID != initial.ticket.runtimeID)
        #expect(!current(replacement))
        let latest = try capture().get()
        #expect(current(latest))
        #expect(rig.movies.ratingWriteContext == context)
        #expect(rig.users.groupActivationID == memberActivation)
    }
}
#endif
