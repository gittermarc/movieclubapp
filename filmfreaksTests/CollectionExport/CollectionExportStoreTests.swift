#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportStoreTests {
    private typealias Club = YearInReviewHistory
    private typealias History = CollectionExportHistory

    @Test func anEmptyLocalPublicationRequiresAlignmentAndACompletedUpdate() async throws {
        let rig = try CollectionExportTestStores(groupID: nil)
        defer { try? rig.resources.dispose() }
        #expect(rig.denial == .unalignedStores)
        rig.users.activate(context: rig.movies.ratingWriteContext)
        let source = try rig.capture().get()
        let empty = try await source.validated()
        #expect(empty.watched.isEmpty)
        #expect(empty.backlog.isEmpty)
        #expect(empty.members.isEmpty)
        #expect(empty.selectedUser == nil)
        #expect(rig.current(source))
        rig.movies.isApplyingCloudUpdate = true
        #expect(rig.denial == .unalignedStores)
        rig.movies.isApplyingCloudUpdate = false
        rig.users.isApplyingCloudUpdate = true
        #expect(rig.denial == .unalignedStores)
        rig.users.isApplyingCloudUpdate = false
        rig.movies.isApplyingRatingUpdate = true
        #expect(rig.denial == .unalignedStores)
        rig.movies.isApplyingRatingUpdate = false
        rig.users.activeRefreshContext = nil
        #expect(!rig.current(source))
    }

    @Test func returningToAGroupRequiresBothNewActivations() async throws {
        let rig = try CollectionExportTestStores()
        defer { try? rig.resources.dispose() }
        await rig.groups.refresh()
        rig.publish(watched: Club.watched)
        let movies = rig.movies
        let users = rig.users
        let first = try rig.capture().get()
        let original = movies.ratingWriteContext
        let activation = users.groupActivationID
        movies.activateGroup(id: "group-b", name: nil, refresh: false)
        #expect(rig.denial == .unalignedStores)
        users.activate(context: movies.ratingWriteContext)
        movies.activateGroup(id: Club.group, name: nil, refresh: false)
        #expect(rig.denial == .unalignedStores)
        rig.publish(watched: Club.watched)
        #expect(!rig.current(first))
        let staleMovies = CollectionExportSource.capture(
            movies: movies, users: users, groups: rig.groups,
            expected: original, memberActivationID: users.groupActivationID
        )
        let staleMembers = CollectionExportSource.capture(
            movies: movies, users: users, groups: rig.groups,
            expected: movies.ratingWriteContext, memberActivationID: activation
        )
        guard case .failure(.unalignedStores) = staleMovies,
              case .failure(.unalignedStores) = staleMembers else {
            Issue.record("Each activation must independently invalidate the original request.")
            return
        }
        let current = try rig.capture().get()
        #expect(rig.current(current))
    }

    @Test func profileAndRosterRoundTripsRevokeTheOldValues() async throws {
        let rig = try CollectionExportTestStores()
        defer { try? rig.resources.dispose() }
        await rig.groups.refresh()
        rig.publish(watched: History.watched, backlog: History.backlog)
        rig.users.selectedUser = Club.a
        let source = try rig.capture().get()
        let revision = rig.movies.libraryRevision
        rig.users.selectedUser = Club.b
        #expect(!rig.current(source))
        rig.users.selectedUser = Club.a
        #expect(!rig.current(source))
        let oldRoster = try rig.capture().get()
        rig.users.users[1].name = "Geändert"
        #expect(!rig.current(oldRoster))
        rig.users.users = Club.members
        #expect(!rig.current(oldRoster))
        rig.users.users.removeAll()
        rig.users.selectedUser = nil
        #expect(rig.movies.libraryRevision == revision)
        let previous = try await source.validated()
        #expect(previous.members == Club.members)
        #expect(previous.selectedUser == Club.a)
        let current = try await rig.capture().get().validated()
        #expect(current.members.isEmpty)
        #expect(current.selectedUser == nil)
        #expect(current.watched == Club.watched)
        #expect(current.backlog == History.backlog)
    }

    @Test func bothListsInvalidateReuseButDoNotMutateEarlierCopies() async throws {
        let rig = try CollectionExportTestStores()
        defer { try? rig.resources.dispose() }
        await rig.groups.refresh()
        rig.publish(watched: History.watched, backlog: History.backlog)
        let original = try rig.capture().get()
        let revision = rig.movies.libraryRevision
        rig.movies.isApplyingCloudUpdate = true
        rig.movies.backlogMovies[1].ratings.removeAll()
        rig.movies.isApplyingCloudUpdate = false
        #expect(!rig.current(original))
        let updated = try rig.capture().get()
        rig.movies.isApplyingCloudUpdate = true
        rig.movies.movies[0].ratings[2].comment = "Neue Fassung"
        rig.movies.isApplyingCloudUpdate = false
        #expect(!rig.current(updated))
        let before = try await original.validated()
        let middle = try await updated.validated()
        let after = try await rig.capture().get().validated()
        #expect(before.validity.libraryRevision == revision)
        #expect(before.backlog == History.backlog)
        #expect(middle.backlog.last?.ratings.isEmpty == true)
        #expect(middle.watched == Club.watched)
        #expect(before.watched == Club.watched)
        #expect(after.watched.first?.ratings.last?.comment == "Neue Fassung")
        #expect(after.validity.isCurrent(movies: rig.movies, users: rig.users, groups: rig.groups))
    }
}
#endif
