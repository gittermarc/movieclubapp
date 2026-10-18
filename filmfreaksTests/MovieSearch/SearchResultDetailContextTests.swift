import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct SearchResultDetailContextTests {
    @Test func membershipTracksAcceptedAddsExternalDeletesAndMovesWithoutReopening() throws {
        let resources = DataSafetyResources(component: "search-detail-membership")
        defer { try? resources.dispose() }
        let store = makeStore(resources)
        let collection = MovieSearchCollection(store: store, selectedUser: { nil })
        let detail = makeDetail(collection)
        let movie = MovieMetadataTestFixtures.makeCompleteMovie()

        #expect(!detail.isInWatched && !detail.isInBacklog)
        let accepted = detail.addMetadataMovieToBacklog(movie)
        #expect(accepted?.destination == .backlog)
        #expect(!detail.isInWatched && detail.isInBacklog)

        store.backlogMovies = []
        #expect(!detail.isInBacklog)
        store.backlogMovies = [movie]
        #expect(detail.isInBacklog)
        let moved = detail.addMetadataMovieToWatched(movie)
        #expect(moved?.destination == .watched)
        #expect(detail.isInWatched && !detail.isInBacklog)

        store.movies = []
        store.backlogMovies = [movie]
        #expect(!detail.isInWatched && detail.isInBacklog)
        store.backlogMovies = []
        #expect(!detail.isInWatched && !detail.isInBacklog)
    }

    @Test func rejectedAddDoesNotCreateAnOptimisticMembership() throws {
        let resources = DataSafetyResources(component: "search-detail-rejection")
        defer { try? resources.dispose() }
        let store = makeStore(resources)
        let movie = MovieMetadataTestFixtures.makeCompleteMovie()
        store.movies = [movie]
        let detail = makeDetail(MovieSearchCollection(store: store, selectedUser: { nil }))

        #expect(detail.addMetadataMovieToBacklog(movie) == nil)
        #expect(detail.isInWatched)
        #expect(!detail.isInBacklog)
        #expect(store.backlogMovies.isEmpty)
    }

    @Test func oldDetailRejectsActionsAfterGroupSwitchAndAfterReturningToTheSameGroup() throws {
        let resources = DataSafetyResources(component: "search-detail-activation")
        defer { try? resources.dispose() }
        let store = makeStore(resources)
        store.currentGroupId = "group-a"
        let collection = MovieSearchCollection(store: store, selectedUser: { nil })
        let originalContext = collection.currentContext
        let detail = makeDetail(collection)
        let movie = MovieMetadataTestFixtures.makeCompleteMovie()

        store.currentGroupId = "group-b"
        #expect(detail.addMetadataMovieToWatched(movie) == nil)
        #expect(store.movies.isEmpty && store.backlogMovies.isEmpty)
        #expect(!detail.isCurrentContext)

        store.currentGroupId = "group-a"
        #expect(store.ratingWriteContext != originalContext)
        #expect(detail.addMetadataMovieToBacklog(movie) == nil)
        #expect(!detail.isCurrentContext)
        #expect(!detail.isInWatched && !detail.isInBacklog)
        #expect(store.movies.isEmpty && store.backlogMovies.isEmpty)
    }

    private func makeStore(_ resources: DataSafetyResources) -> MovieStore {
        MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false
        ))
    }

    private func makeDetail(_ collection: MovieSearchCollection) -> SearchResultDetailView {
        SearchResultDetailView(
            result: MovieMetadataTestFixtures.makeMovieResult(id: 42, title: "Arrival", releaseDate: "2016-11-10"),
            collection: collection,
            context: collection.currentContext
        )
    }
}
