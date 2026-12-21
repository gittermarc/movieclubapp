#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportOpeningAccessTests {
    private typealias Club = YearInReviewHistory
    private typealias Fixture = CollectionExportRevocation

    @Test(arguments: [false, true])
    func transientAccountOrRootDenialRevokesEvenAnIdenticalTicket(account: Bool) async throws {
        try await Fixture.check { test in
            let groups = test.stores.groups
            let original = groups.discovery
            let source = try test.stores.capture().get()
            if account {
                groups.discovery.account = .noAccount
                #expect(test.stores.denial == .accountUnavailable)
            } else {
                groups.discovery.owned.rootProblems[Club.group] = GroupDiscoveryTestFixtures.denied
                #expect(test.stores.denial == .accessDenied)
            }
            groups.discovery = original
            #expect(test.stores.current(source))
        }
    }

    @Test func unrelatedErrorsPreserveAStillVerifiedTargetUntilItsOwnAccessIsLost() async throws {
        try await Fixture.check { test in
            let movies = test.stores.movies
            let groups = test.stores.groups
            var partial = groups.discovery
            partial.phase = .partial
            partial.shared.isComplete = false
            partial.shared.problems = [GroupDiscoveryTestFixtures.temporary]
            groups.discovery = partial
            movies.cacheLoadErrors[movies.groupKey("another-group")] = "Unlesbar"
            movies.ratingOperationErrors[movies.groupKey(Club.group)] = "Schreibfehler"
            #expect(test.stores.denial == nil)
            #expect(test.opening.generation == test.token)
            #expect(test.opening.file(generation: test.token) != nil)
            groups.discovery.phase = .loading
            groups.discovery = partial
        }
    }

    @Test func aNewAccountSessionCannotReauthorizeAFileFromTheSameGroup() async throws {
        try await Fixture.check { test in
            let groups = test.stores.groups
            let previous = groups.discoveryTicket
            let context = test.stores.movies.ratingWriteContext
            let reader = try #require(groups.discoveryReader as? GroupDiscoveryTestReader)
            groups.invalidateDiscoverySession()
            reader.account = .noAccount
            await groups.refresh()
            #expect(test.stores.denial == .accountUnavailable)
            reader.account = .available
            let recovered = await groups.refresh()
            #expect(recovered.ticket.runtimeID != previous.runtimeID)
            #expect(test.stores.movies.ratingWriteContext == context)
            #expect(test.stores.denial == nil)
        }
    }

    @Test func routeRoundTripIsRejectedByTheFirstReadBeforeAnyStoreNotification() async throws {
        try await Fixture.check { test in
            let groups = test.stores.groups
            let previous = groups.discovery.ticket
            let center = NotificationCenter()
            let target = try #require(groups.discovery.entry(for: Club.group)?.context)
            var other = target
            other.ownerName = "another-owner"
            GroupDiscoveryTestFixtures.cache(other, in: groups.defaults, center: center)
            GroupDiscoveryTestFixtures.cache(target, in: groups.defaults, center: center)
            #expect(groups.discovery.ticket == previous)
            #expect(groups.discoveryTicket.contextRevision != previous.contextRevision)
            #expect(test.opening.file(generation: test.token) == nil)
        }
    }

    enum Session: Sendable { case films, members, discovery }

    @Test(arguments: [Session.films, .members, .discovery])
    func unpublishedSessionChangesAreCheckedOnEveryAccess(session: Session) async throws {
        try await Fixture.check { test in
            let opening = test.opening
            switch session {
            case .films:
                test.stores.movies.invalidateCloudRefreshRuntime()
                #expect(opening.preview == nil)
            case .members:
                test.stores.users.invalidateRefreshSession()
                #expect(opening.file(generation: test.token) == nil)
            case .discovery:
                test.stores.groups.discoveryRuntimeID = UUID()
                let accepted = opening.confirm(generation: test.token)
                #expect(!accepted)
            }
        }
    }

    @Test func aGenuinelyLocalFileDoesNotDependOnUnrelatedCloudDiscovery() async throws {
        let stores = try CollectionExportTestStores(groupID: nil)
        defer { try? stores.resources.dispose() }
        var movie = Club.film(44, "Lokal", nil)
        movie.groupId = nil
        stores.publish(watched: [movie])
        let opening = stores.openExport()
        defer { opening.close() }
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        let token = opening.generation
        let confirmed = opening.confirm(generation: token)
        try #require(confirmed)
        let file = try #require(opening.file(generation: token))
        stores.groups.invalidateDiscoverySession()
        stores.groups.discovery.account = .restricted
        #expect(opening.generation == token)
        #expect(opening.preview?.filmCount == 1)
        #expect(opening.file(generation: token) == file)
    }
}
#endif
