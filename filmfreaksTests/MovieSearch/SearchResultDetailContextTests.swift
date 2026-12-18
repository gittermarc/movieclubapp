import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct SearchResultDetailContextTests {
    @Test func bothDetailsWaitForConfirmationAndRevalidateLocallyForTheCurrentMember() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let coordinator = makeCoordinator()
        let result = MovieMetadataTestFixtures.makeMovieResult()
        publish([result], source: .recommendations, to: coordinator)
        func newDetail() -> SearchResultDetailView {
            makeDetail(MovieSearchCollection(store: rig.movies, userStore: rig.users))
        }
        let first = newDetail()
        let second = newDetail()
        let actions = MovieFeedbackActions()
        let otherActions = MovieFeedbackActions()
        func feed(_ detail: SearchResultDetailView, _ owner: MovieFeedbackActions) -> MovieDetailRecommendationFeed {
            detail.recommendationFeed(coordinator: coordinator, store: store, actions: owner)
        }
        #expect(!feed(first, actions).isReady)
        #expect(feed(first, actions).presentation == nil)
        _ = try await rig.loadedContext(store)
        let hide = try #require(feed(first, actions).onHide)
        rig.files.arm(.holdAfterWrite)
        hide(result)
        try #require(actions.busy)
        try await rig.files.gate.started.wait()
        #expect(feed(first, actions).presentation?.items.map(\.id) == [70])
        #expect(feed(second, otherActions).presentation?.items.map(\.id) == [70])
        #expect(actions.receipt == nil)
        rig.files.gate.release()
        try await dataSafetyEventually("Wait for the local hide confirmation") { !actions.busy }
        #expect(actions.receipt?.entry.movieID == 70)
        #expect(otherActions.receipt == nil)
        #expect(feed(first, actions).presentation == nil)
        publish([result], source: .similar, to: coordinator, freshness: .fresh)
        #expect(feed(second, otherActions).presentation == nil)
        #expect(coordinator.recommendations == [result])

        rig.users.selectedUser = MovieTasteClubFixture.generous
        let next = newDetail()
        #expect(!first.isCurrentContext)
        #expect(!feed(next, otherActions).isReady)
        #expect(feed(next, otherActions).presentation == nil)
        _ = try await rig.loadedContext(store)
        #expect(feed(next, otherActions).presentation?.items.map(\.id) == [70])
        rig.users.selectedUser = nil
        let generic = feed(newDetail(), otherActions)
        #expect(generic.presentation?.items.map(\.id) == [70])
        #expect(generic.onHide == nil)
    }

    @Test func delayedMenuRejectsForeignCardsChangedSourceNewMembershipAndReplacedSheet() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        _ = try await rig.loadedContext(store)
        let coordinator = makeCoordinator()
        let actions = MovieFeedbackActions()
        let collection = MovieSearchCollection(store: rig.movies, userStore: rig.users)
        let result = MovieMetadataTestFixtures.makeMovieResult()
        let source = MovieMetadataTestFixtures.makeMovieResult(id: 42, title: "Arrival")
        let host = MovieSearchDetailPresentation()
        host.open(source, context: collection.actionContext, focusRecommendations: true,
                  makeCoordinator: { coordinator })
        let destination = try #require(host.destination)
        let detail = SearchResultDetailView(
            result: source, collection: collection, context: collection.currentContext,
            loadCoordinator: coordinator, isCurrentDestination: host.validity(for: destination.id)
        )
        publish([result], source: .recommendations, to: coordinator)
        let original = detail.recommendationFeed(coordinator: coordinator, store: store, actions: actions)
        let hide = try #require(original.onHide)
        hide(MovieMetadataTestFixtures.makeMovieResult(id: 71))
        #expect(!actions.busy)
        publish([result], source: .similar, to: coordinator)
        hide(result)
        #expect(!actions.busy)
        publish([result], source: .recommendations, to: coordinator)
        rig.movies.backlogMovies = [Movie(title: result.title, year: "2017", tmdbId: result.id)]
        hide(result)
        #expect(!actions.busy)
        rig.movies.backlogMovies = []
        host.destination = nil
        host.open(source, context: collection.actionContext, focusRecommendations: true,
                  makeCoordinator: { coordinator })
        hide(result)
        #expect(!actions.busy)
        #expect(store.entries.isEmpty)
    }

    private func makeCoordinator() -> MovieMetadataLoadCoordinator {
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { id in MovieMetadataTestFixtures.makeDetails(id: id) },
            fetchMovieWatchProviders: { _, _ in nil },
            now: { Date(timeIntervalSince1970: 1_700_000_000) }
        ))
        return MovieMetadataLoadCoordinator(dependencies: .init(
            repository: repository, ingestPopularityFromCredits: { _, _ in }
        ))
    }

    private func publish(_ page: [TMDbMovieResult], source: MovieMetadataRecommendationSource,
                         to coordinator: MovieMetadataLoadCoordinator, freshness: TMDbMetadataCacheFreshness = .stale) {
        let response = MovieMetadataResponse(
            details: MovieMetadataTestFixtures.makeDetails(), watchProvidersCountry: nil,
            recommendations: page, recommendationsSource: source
        )
        coordinator.applyRepositoryResult(.init(response: response, freshness: freshness),
                                          movieId: 42, effectiveRegionCode: "DE")
    }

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
