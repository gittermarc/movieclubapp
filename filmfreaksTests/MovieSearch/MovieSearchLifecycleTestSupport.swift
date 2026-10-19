import Foundation
@testable import filmfreaks

@MainActor
enum MovieSearchLifecycleTestSupport {
    static func model(
        search: ((String, Int) async throws -> TMDbSearchResponse)? = nil,
        discovery: ((MovieDiscoveryRequest, Bool) async -> MovieDiscoveryLoadResult)? = nil,
        addHistory: @escaping (String) -> Void = { _ in }
    ) -> MovieSearchViewModel {
        MovieSearchViewModel(existingWatched: [], dependencies: .init(
            searchMoviesPaged: search ?? { _, _ in response(id: 1) },
            loadRecentQueries: { ["Global history"] },
            addRecentQuery: addHistory,
            clearRecentQueries: {},
            discovery: MovieDiscoverySnapshotTestClient.client(now: { Date(timeIntervalSince1970: 10_000) },
                load: discovery ?? { _, _ in shelves(id: 1) }),
            now: { Date(timeIntervalSince1970: 10_000) }
        ))
    }

    static func response(id: Int, page: Int = 1, pages: Int = 2) -> TMDbSearchResponse {
        TMDbSearchResponse(page: page, results: [result(id: id)], total_pages: pages, total_results: 2)
    }

    static func result(id: Int) -> TMDbMovieResult {
        TMDbMovieResult(id: id, title: "Film \(id)", release_date: "2024-01-01", vote_average: 7, poster_path: nil)
    }

    static func shelves(id: Int, stale: Bool = false) -> MovieDiscoveryLoadResult {
        MovieDiscoveryLoadResult(shelves: [.init(kind: .popular, results: [result(id: id)])], usedStaleCache: stale)
    }

    static func context(group: String = "A") -> MovieRatingWriteContext {
        MovieRatingWriteContext(groupId: group, activationID: UUID())
    }

    static func movie(id: Int) -> Movie {
        Movie(title: "Film \(id)", year: "2024", tmdbId: id)
    }

    static func load(_ model: MovieSearchViewModel, region: String = "DE", providers: Set<Int> = [], query: String = "") async {
        await model.loadDiscoveryIfNeeded(query: query, isSearchFieldFocused: false,
                                         localWatchedKeys: [], localBacklogKeys: [],
                                         regionCode: region, preferredProviderIDs: providers)
    }
}
