import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchActionContextTests {
    typealias Fixture = MovieSearchLifecycleTestSupport

    @Test func staleCardAndDetailCannotAddAfterAnImmediateProfileRoundtrip() throws {
        try withStores { movies, users in
            let collection = MovieSearchCollection(store: movies, userStore: users)
            let original = collection.actionContext
            let detail = SearchResultDetailView(result: Fixture.result(id: 81), collection: collection,
                                                context: original.writeContext, actionContext: original)
            let first = users.selectedUser
            users.selectedUser = users.users[1]
            #expect(!collection.isCurrent(original))
            users.selectedUser = first
            // No await or observer turn between the roundtrip and either action.
            #expect(!collection.isCurrent(original))
            #expect(!detail.isCurrentContext)
            #expect(collection.add(Fixture.movie(id: 81), to: .backlog, actionContext: original) == nil)
            #expect(detail.addMetadataMovieToWatched(Fixture.movie(id: 81)) == nil)
            #expect(movies.movies.isEmpty && movies.backlogMovies.isEmpty)
            #expect(collection.actionContext.writeContext == original.writeContext)
        }
    }

    @Test func groupRoundtripCannotReviveAnOldActionEvenWithTheSameProfile() throws {
        try withStores { movies, users in
            let collection = MovieSearchCollection(store: movies, userStore: users)
            let original = collection.actionContext
            movies.currentGroupId = "other-group"
            movies.currentGroupId = original.writeContext.groupId
            #expect(!collection.isCurrent(original))
            #expect(collection.add(Fixture.movie(id: 82), to: .watched, actionContext: original) == nil)
            #expect(movies.movies.isEmpty && movies.backlogMovies.isEmpty)
        }
    }

    @Test func acceptedBacklogImmediatelyUsesExistingMembershipAndDuplicateRules() throws {
        try withStores { movies, users in
            let collection = MovieSearchCollection(store: movies, userStore: users)
            let context = collection.actionContext
            let result = Fixture.result(id: 83)
            let first = try #require(collection.add(MovieSearchMapper.convertToMovie(result),
                                                    to: .backlog, actionContext: context))
            #expect(first.didInsert && first.destination == .backlog)
            #expect(MovieDiscoveryMembershipResolver.isKnown(result, watched: collection.watched,
                backlog: collection.backlog, localWatchedKeys: [], localBacklogKeys: []))
            let second = try #require(collection.add(MovieSearchMapper.convertToMovie(result),
                                                     to: .backlog, actionContext: context))
            #expect(!second.didInsert)
            #expect(collection.backlog.count == 1)
            let moved = try #require(collection.add(MovieSearchMapper.convertToMovie(result),
                                                    to: .watched, actionContext: context))
            #expect(moved.destination == .watched)
            #expect(collection.backlog.isEmpty && collection.watched.count == 1)
            #expect(collection.add(MovieSearchMapper.convertToMovie(result),
                                   to: .backlog, actionContext: context) == nil)
            #expect(collection.backlog.isEmpty)
        }
    }

    @Test func sameProfileMetadataKeepsActionsValidAndTitleYearFallbackStillDeduplicates() throws {
        try withStores { movies, users in
            let collection = MovieSearchCollection(store: movies, userStore: users)
            let context = collection.actionContext
            var renamed = try #require(users.selectedUser)
            renamed.name = "Neuer Anzeigename"
            users.selectedUser = renamed
            #expect(collection.isCurrent(context))
            let result = Fixture.result(id: 84)
            movies.backlogMovies = [Movie(title: result.title, year: "2024")]
            let accepted = try #require(collection.add(MovieSearchMapper.convertToMovie(result),
                                                       to: .backlog, actionContext: context))
            #expect(!accepted.didInsert)
            #expect(collection.backlog.count == 1)
            #expect(MovieDiscoveryMembershipResolver.matches(result, movie: collection.backlog[0]))
        }
    }

    @Test func delayedActionCannotAttributeAnAddToANewlySelectedProfile() async throws {
        let resources = DataSafetyResources(component: "search-delayed-action")
        defer { try? resources.dispose() }
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false))
        let users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults)
        users.users = [User(name: "Profil A"), User(name: "Profil B")]
        users.selectedUser = users.users[0]
        let collection = MovieSearchCollection(store: movies, userStore: users)
        let original = collection.actionContext
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let pending = Task { @MainActor in
            await gate.wait()
            return collection.add(Fixture.movie(id: 85), to: .backlog, actionContext: original)
        }
        try await dataSafetyEventually("The captured action must be held before switching profiles.") { gate.isHolding }
        users.selectedUser = users.users[1]
        gate.release()
        let result = await pending.value
        #expect(result == nil)
        #expect(movies.movies.isEmpty && movies.backlogMovies.isEmpty)
        let current = try #require(collection.add(Fixture.movie(id: 85), to: .backlog,
                                                  actionContext: collection.actionContext))
        #expect(current.movie.addedById == users.users[1].id)
    }

    private func withStores(_ operation: (MovieStore, UserStore) throws -> Void) throws {
        let resources = DataSafetyResources(component: "search-actions")
        defer { try? resources.dispose() }
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false))
        let users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults)
        users.users = [User(name: "Profil A"), User(name: "Profil B")]
        users.selectedUser = users.users[0]
        movies.movies = []
        movies.backlogMovies = []
        try operation(movies, users)
    }
}
