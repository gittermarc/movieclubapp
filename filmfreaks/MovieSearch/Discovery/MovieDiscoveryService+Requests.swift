import Foundation

extension MovieDiscoveryService {
    func fetchShelfResponse(
        kind: MovieDiscoveryShelfKind,
        transport: MovieDiscoveryTransport
    ) async throws -> (response: MovieDiscoveryResponse, incomplete: Bool) {
        let results: [TMDbMovieResult]
        switch kind {
        case .personalizedRecommendations:
            return try await recommendations(seedIDs: transport.seedIDs)
        case .preferredProviders:
            if transport.preferredProviderIDs.isEmpty {
                results = []
            } else {
                results = try await dependencies.fetchDiscoverMoviesWithWatchProviders(
                    transport.regionCode, transport.preferredProviderIDs, ["flatrate", "free", "ads"], 1
                ).results
            }
        case .trending:
            results = try await dependencies.fetchTrendingMovies(.week, 1).results
        case .nowPlaying:
            results = try await dependencies.fetchNowPlayingMovies(transport.regionCode, 1).results
        case .topRated:
            results = try await dependencies.fetchTopRatedMovies(1).results
        case .popular:
            results = try await dependencies.fetchPopularMovies(1).results
        }
        return (MovieDiscoveryResponse(kind: kind, results: results, generatedAt: dependencies.now()), false)
    }

    private func recommendations(seedIDs: [Int]) async throws -> (MovieDiscoveryResponse, Bool) {
        var pages = MovieDiscoveryRecommendationPages()
        for id in seedIDs {
            try Task.checkCancellation()
            do {
                let page = try await dependencies.fetchMovieRecommendations(id, 1)
                try Task.checkCancellation()
                pages.append(page, seed: id, source: .recommendations)
            } catch {
                if isCancellation(error) { throw CancellationError() }
                if case TMDbError.missingAPIKey = error { throw error }
                if case TMDbError.invalidURL = error { throw error }
                if error is DataSafetyIsolationError { throw error }
                pages.recordFailure()
            }
            if !pages.hasBudget { break }
        }
        if pages.needsSimilar, let first = seedIDs.first {
            try Task.checkCancellation()
            let page = try await dependencies.fetchMovieSimilar(first, 1)
            try Task.checkCancellation()
            pages.append(page, seed: first, source: .similar)
        }
        return (try pages.response(seedIDs: seedIDs, at: dependencies.now()), pages.incomplete)
    }

    func isCancellation(_ error: Error) -> Bool {
        Task.isCancelled || error is CancellationError || (error as? URLError)?.code == .cancelled
    }

    func errorMessage(for error: Error) -> String {
        if case TMDbError.missingAPIKey = error {
            return "TMDb API-Key fehlt. Bitte TMDB_API_KEY in der Info.plist setzen."
        }
        return MovieSearchFailureCopy.message(for: error, fallback: "Konnte diese Discovery-Reihe nicht laden.")
    }
}
