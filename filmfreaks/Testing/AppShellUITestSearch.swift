#if DEBUG
import Foundation

@MainActor
enum AppShellUITestSearch {
    static func makeModel(movies: [Movie], backlog: [Movie], discovery: MovieDiscoveryClient? = nil,
                          trace: AppShellUITestSearchTrace? = nil) -> MovieSearchViewModel {
        MovieSearchViewModel(existingWatched: movies, existingBacklog: backlog, dependencies: .init(
            searchMoviesPaged: { query, page in
                if let trace { return try trace.reply(to: query, page: page) }
                if AppShellUITestDiscoveryData.isEnabled { return AppShellUITestDiscoveryData.search(page: page) }
                return TMDbSearchResponse(page: page, results: [result], total_pages: 1, total_results: 1)
            },
            loadRecentQueries: { [] },
            addRecentQuery: { _ in },
            clearRecentQueries: {},
            discovery: discovery ?? discoveryClient(trace: trace),
            now: { Date(timeIntervalSince1970: 1_700_000_000) },
            makeSearchMetadata: { localMetadata() }
        ))
    }

    /// The ordinary results menu uses the same sheet as the club. Keep its
    /// details and optional lookups inside this test session as well.
    private static func localMetadata() -> MovieMetadataLoadCoordinator {
        let hits = AppShellUITestDiscoveryData.isEnabled
            ? [1, 2].flatMap { AppShellUITestDiscoveryData.search(page: $0).results }
            : [result]
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { id in
                guard let hit = hits.first(where: { $0.id == id }) else { throw TMDbError.requestFailed }
                return TMDbMovieDetails(id: id, title: hit.title, release_date: hit.release_date,
                                        vote_average: hit.vote_average, poster_path: hit.poster_path)
            },
            fetchMovieWatchProviders: { _, _ in nil },
            now: { Date(timeIntervalSince1970: 1_700_000_000) }
        ))
        return MovieMetadataLoadCoordinator(dependencies: .init(
            repository: repository, ingestPopularityFromCredits: { _, _ in }
        ))
    }

    private static func discoveryClient(trace: AppShellUITestSearchTrace?) -> MovieDiscoveryClient {
        let enabled = AppShellUITestDiscoveryData.isEnabled
        return MovieDiscoveryClient(kinds: enabled ? [.topRated, .popular] : []) { request, kinds, _ in
            let shelves = await MainActor.run {
                trace?.record(kinds)
                return AppShellUITestDiscoveryData.shelves(request: request).shelves
            }
            return AsyncStream { continuation in
                for kind in kinds {
                    guard let shelf = shelves.first(where: { $0.kind == kind }) else { continue }
                    let date = Date(timeIntervalSince1970: 1_700_000_000)
                    let dates = TMDbMetadataCachePolicy.recommendations.dates(now: date)
                    continuation.yield(.loaded(MovieDiscoveryShelfValue(shelf: shelf,
                        freshUntil: dates.expiresAt, usableUntil: dates.staleUntil)))
                }
                continuation.finish()
            }
        }
    }

    nonisolated private static var result: TMDbMovieResult {
        TMDbMovieResult(id: 910_010, title: "Lokaler Suchtreffer", release_date: "2026-01-01",
                        vote_average: 7, poster_path: nil)
    }
}

private struct AppShellUITestGoalsCloud: GoalsCloudSyncing {
    func fetchGoals(forGroupId groupId: String?) async throws -> [Int: Int] {
        await MainActor.run { AppShellUITestConfiguration.usesClubHomeData ? [2030: 12] : [:] }
    }
    func saveGoal(year: Int, target: Int, groupId: String?) async throws {}
    func fetchCustomGoals(forGroupId groupId: String?) async throws -> ViewingCustomGoalsPayload {
        ViewingCustomGoalsPayload()
    }
    func saveCustomGoals(_ payload: ViewingCustomGoalsPayload, groupId: String?) async throws {}
}

extension GoalsStore {
    static func appShellUITest(defaults: UserDefaults, movieStore: MovieStore) -> GoalsStore {
        GoalsStore(userDefaults: defaults, cloudStore: AppShellUITestGoalsCloud(),
                   contextProvider: { movieStore.ratingWriteContext })
    }
}
#endif
