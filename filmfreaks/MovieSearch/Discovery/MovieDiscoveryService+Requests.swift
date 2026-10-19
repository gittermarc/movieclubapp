import Foundation

extension MovieDiscoveryService {
    func fetchShelfResponse(
        kind: MovieDiscoveryShelfKind,
        request: MovieDiscoveryRequest
    ) async throws -> MovieDiscoveryResponse {
        let results: [TMDbMovieResult]
        let seedTitle: String?

        switch kind {
        case .personalizedRecommendations:
            let seeds = MovieDiscoverySeedBuilder.seedMovies(from: request.existingWatched).prefix(3)
            seedTitle = seeds.first?.title
            guard !seeds.isEmpty else {
                return MovieDiscoveryResponse(
                    kind: kind,
                    results: [],
                    seedTitle: nil,
                    generatedAt: dependencies.now()
                )
            }

            var aggregated: [TMDbMovieResult] = []
            for seed in seeds {
                try Task.checkCancellation()
                guard let tmdbId = seed.tmdbId else { continue }
                let response = try await dependencies.fetchMovieRecommendations(tmdbId, 1)
                aggregated.append(contentsOf: response.results)
                if aggregated.count >= 80 { break }
            }

            if aggregated.isEmpty,
               let firstID = seeds.first?.tmdbId {
                let response = try await dependencies.fetchMovieSimilar(firstID, 1)
                aggregated = response.results
            }
            results = aggregated

        case .preferredProviders:
            seedTitle = nil
            guard !request.preferredProviderIDs.isEmpty else {
                return MovieDiscoveryResponse(
                    kind: kind,
                    results: [],
                    seedTitle: nil,
                    generatedAt: dependencies.now()
                )
            }
            results = try await dependencies.fetchDiscoverMoviesWithWatchProviders(
                request.regionCode,
                request.preferredProviderIDs.sorted(),
                ["flatrate", "free", "ads"],
                1
            ).results

        case .trending:
            seedTitle = nil
            results = try await dependencies.fetchTrendingMovies(.week, 1).results

        case .nowPlaying:
            seedTitle = nil
            results = try await dependencies.fetchNowPlayingMovies(request.regionCode, 1).results

        case .topRated:
            seedTitle = nil
            results = try await dependencies.fetchTopRatedMovies(1).results

        case .popular:
            seedTitle = nil
            results = try await dependencies.fetchPopularMovies(1).results
        }

        return MovieDiscoveryResponse(
            kind: kind,
            results: results,
            seedTitle: seedTitle,
            generatedAt: dependencies.now()
        )
    }

    func errorMessage(for error: Error) -> String {
        if case TMDbError.missingAPIKey = error {
            return "TMDb API-Key fehlt. Bitte TMDB_API_KEY in der Info.plist setzen."
        }
        return "Konnte diese Discovery-Reihe nicht laden."
    }
}
