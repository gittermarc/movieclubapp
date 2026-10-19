import Foundation

extension MovieDiscoveryService {
    func readCachedResponse(kind: MovieDiscoveryShelfKind, request: MovieDiscoveryRequest) async -> MovieDiscoveryStoredResponse? {
        guard let cacheStore else { return nil }
        let key = MovieDiscoveryCacheKey.cacheKey(kind: kind, request: request)
        guard let read = await cacheStore.read(MovieDiscoveryResponse.self, for: key, now: dependencies.now()),
              read.entry.key == key, read.freshness.isUsable else { return nil }
        let response: MovieDiscoveryResponse
        if read.entry.isNegative {
            response = MovieDiscoveryResponse(kind: kind, results: [], seedTitle: nil, generatedAt: read.entry.createdAt)
        } else {
            guard let payload = read.payload, payload.kind == kind else { return nil }
            response = payload
        }
        return MovieDiscoveryStoredResponse(response: response, freshness: read.freshness,
            freshUntil: read.entry.expiresAt, usableUntil: read.entry.staleUntil)
    }

    func fetchStoredResponse(kind: MovieDiscoveryShelfKind, request: MovieDiscoveryRequest) async -> Result<MovieDiscoveryStoredResponse, MovieDiscoveryShelfFailure> {
        do {
            try Task.checkCancellation()
            let response = try await fetchShelfResponse(kind: kind, request: request)
            try Task.checkCancellation()
            let policy: TMDbMetadataCachePolicy = response.results.isEmpty ? .negativeRecommendations : .recommendations
            let date = dependencies.now()
            await cacheStore?.write(response, for: MovieDiscoveryCacheKey.cacheKey(kind: kind, request: request),
                policy: policy, now: date, isNegative: response.results.isEmpty)
            let dates = policy.dates(now: date)
            return .success(MovieDiscoveryStoredResponse(response: response, freshness: .fresh,
                freshUntil: dates.expiresAt, usableUntil: dates.staleUntil))
        } catch {
            return .failure(MovieDiscoveryShelfFailure(message: errorMessage(for: error)))
        }
    }
}
