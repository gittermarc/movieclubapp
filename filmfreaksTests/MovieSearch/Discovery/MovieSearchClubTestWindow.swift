import Foundation
import Synchronization
import Testing
@testable import filmfreaks

private nonisolated final class MovieSearchRankingCount: Sendable {
    private let storage = Mutex<Int>(0)
    var count: Int { storage.withLock { $0 } }
    func record() { storage.withLock { $0 += 1 } }
}

@MainActor
final class MovieSearchClubTestWindow {
    private typealias Club = MovieTasteClubFixture
    let store: MovieRatingIntegrationFixture
    let movies: MovieStore
    let users: UserStore
    let collection: MovieSearchCollection
    let model: MovieSearchViewModel
    private let counter: MovieSearchRankingCount

    var projections: Int { counter.count }
    var row: MovieDiscoveryShelfState? {
        model.discoveryRows.first { $0.kind == .personalizedRecommendations }
    }
    var ranked: [MovieRankedDiscovery] { row?.value?.rankedRecommendations ?? [] }

    init(_ transport: MovieSearchClubTestTransport,
         client: MovieDiscoveryClient? = nil, includePopular: Bool = false, excluded: UInt8? = nil) throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let fixture = try MovieRatingIntegrationFixture(groupId: Club.group)
        fixture.defaults.set("DE", forKey: WatchProvidersRegionSettings.storageKey)
        var watched = MovieDiscoveryOriginFixture.request().existingWatched
        watched[0].ratings = [Club.row(51, Club.strict, 9)]
        watched[1].ratings = [Club.row(55, Club.strict, 3)]
        watched[2].ratings = []
        do {
            try fixture.persistence.saveMoviesImmediately(watched, groupId: Club.group)
            if let excluded {
                try fixture.persistence.saveBacklogMoviesImmediately([Club.film(excluded, [])], groupId: Club.group)
            }
        } catch {
            fixture.cleanup()
            throw error
        }
        let movies = fixture.makeStore()
        let users = UserStore(useCloud: false, persistence: fixture.persistence, defaults: fixture.defaults,
                              automaticallyLoadInitialCloudData: false, contextProvider: { movies.ratingWriteContext })
        users.activate(context: movies.ratingWriteContext)
        users.users = [Club.strict, Club.quiet]
        users.selectedUser = Club.quiet
        self.store = fixture
        self.movies = movies
        self.users = users
        collection = MovieSearchCollection(store: movies, userStore: users)
        let discovery = client ?? transport.client(service: transport.service(directory: fixture.rootURL),
                                                    includePopular: includePopular)
        let count = MovieSearchRankingCount()
        counter = count
        model = MovieSearchViewModel(existingWatched: [], dependencies: .init(
            searchMoviesPaged: { _, _ in throw TMDbError.requestFailed },
            loadRecentQueries: { [] }, addRecentQuery: { _ in }, clearRecentQueries: {},
            discovery: discovery, now: transport.clock.now,
            rankClub: { value, request, input, hiddenIDs in
                count.record()
                return value.ranked(for: request, input: input, hiddenIDs: hiddenIDs)
            }
        ))
        model.bindDiscovery(to: collection, defaults: fixture.defaults)
    }

    func load(force: Bool = false, kind: MovieDiscoveryShelfKind? = nil) async {
        await model.loadBoundDiscoveryIfNeeded(isSearchFieldFocused: false, force: force, kind: kind)
    }

    func save(_ points: Int, comment: String? = nil) async throws {
        store.clock.advance(by: 1)
        let rating = Club.row(51, Club.strict, points, comment: comment)
        let result = await movies.upsertRating(for: Club.id(11), rating: rating, context: movies.ratingWriteContext)
        try #require(result == .savedPendingSync)
    }

    func close() {
        model.suspend()
        store.cleanup()
    }
}
