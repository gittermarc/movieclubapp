#if DEBUG
import Foundation

@MainActor
enum AppShellUITestSearch {
    static func makeModel(movies: [Movie], backlog: [Movie]) -> MovieSearchViewModel {
        MovieSearchViewModel(existingWatched: movies, existingBacklog: backlog, dependencies: .init(
            searchMoviesPaged: { _, page in
                if AppShellUITestDiscoveryData.isEnabled { return AppShellUITestDiscoveryData.search(page: page) }
                return TMDbSearchResponse(page: page, results: [result], total_pages: 1, total_results: 1)
            },
            loadRecentQueries: { [] },
            addRecentQuery: { _ in },
            clearRecentQueries: {},
            loadDiscoveryShelves: { request, _ in
                if AppShellUITestDiscoveryData.isEnabled { return AppShellUITestDiscoveryData.shelves(request: request) }
                return MovieDiscoveryLoadResult(shelves: [], usedStaleCache: false)
            },
            now: { Date(timeIntervalSince1970: 1_700_000_000) }
        ))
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
