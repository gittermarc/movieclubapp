import Foundation

extension MovieDiscoveryService {
    struct Dependencies {
        var fetchTrendingMovies: (TMDbTrendingTimeWindow, Int) async throws -> TMDbSearchResponse
        var fetchNowPlayingMovies: (String?, Int) async throws -> TMDbSearchResponse
        var fetchTopRatedMovies: (Int) async throws -> TMDbSearchResponse
        var fetchPopularMovies: (Int) async throws -> TMDbSearchResponse
        var fetchMovieRecommendations: (Int, Int) async throws -> TMDbSearchResponse
        var fetchMovieSimilar: (Int, Int) async throws -> TMDbSearchResponse
        var fetchDiscoverMoviesWithWatchProviders: (String?, [Int], [String], Int) async throws -> TMDbSearchResponse
        var now: () -> Date

        init(
            fetchTrendingMovies: @escaping (TMDbTrendingTimeWindow, Int) async throws -> TMDbSearchResponse,
            fetchNowPlayingMovies: @escaping (String?, Int) async throws -> TMDbSearchResponse,
            fetchTopRatedMovies: @escaping (Int) async throws -> TMDbSearchResponse,
            fetchPopularMovies: @escaping (Int) async throws -> TMDbSearchResponse,
            fetchMovieRecommendations: @escaping (Int, Int) async throws -> TMDbSearchResponse,
            fetchMovieSimilar: @escaping (Int, Int) async throws -> TMDbSearchResponse,
            fetchDiscoverMoviesWithWatchProviders: @escaping (String?, [Int], [String], Int) async throws -> TMDbSearchResponse = { _, _, _, _ in
                TMDbSearchResponse(page: 1, results: [], total_pages: 1, total_results: 0)
            },
            now: @escaping () -> Date = { Date() }
        ) {
            self.fetchTrendingMovies = fetchTrendingMovies
            self.fetchNowPlayingMovies = fetchNowPlayingMovies
            self.fetchTopRatedMovies = fetchTopRatedMovies
            self.fetchPopularMovies = fetchPopularMovies
            self.fetchMovieRecommendations = fetchMovieRecommendations
            self.fetchMovieSimilar = fetchMovieSimilar
            self.fetchDiscoverMoviesWithWatchProviders = fetchDiscoverMoviesWithWatchProviders
            self.now = now
        }

        nonisolated static var live: Dependencies {
            Dependencies(
                fetchTrendingMovies: { timeWindow, page in
                    try await TMDbAPI.shared.fetchTrendingMovies(timeWindow: timeWindow, page: page)
                },
                fetchNowPlayingMovies: { region, page in
                    try await TMDbAPI.shared.fetchNowPlayingMovies(region: region, page: page)
                },
                fetchTopRatedMovies: { page in
                    try await TMDbAPI.shared.fetchTopRatedMovies(page: page)
                },
                fetchPopularMovies: { page in
                    try await TMDbAPI.shared.fetchPopularMovies(page: page)
                },
                fetchMovieRecommendations: { id, page in
                    try await TMDbAPI.shared.fetchMovieRecommendations(id: id, page: page)
                },
                fetchMovieSimilar: { id, page in
                    try await TMDbAPI.shared.fetchMovieSimilar(id: id, page: page)
                },
                fetchDiscoverMoviesWithWatchProviders: { region, providerIDs, monetizationTypes, page in
                    try await TMDbAPI.shared.fetchDiscoverMoviesWithWatchProviders(
                        region: region,
                        providerIDs: providerIDs,
                        monetizationTypes: monetizationTypes,
                        page: page
                    )
                },
                now: { Date() }
            )
        }
    }
}
