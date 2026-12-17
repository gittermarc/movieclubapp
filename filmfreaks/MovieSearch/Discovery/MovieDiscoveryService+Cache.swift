import Foundation

extension MovieDiscoveryService {
    func readCachedResponse(kind: MovieDiscoveryShelfKind,
                            transport: MovieDiscoveryTransport) async -> MovieDiscoveryStoredResponse? {
        guard let cacheStore else { return nil }
        let key = MovieDiscoveryCacheKey.cacheKey(kind: kind, transport: transport)
        guard let read = await cacheStore.read(MovieDiscoveryResponse.self, for: key, now: dependencies.now()),
              read.entry.key == key else { return nil }
        let freshness = read.entry.freshness(now: dependencies.now())
        guard freshness.isUsable else { return nil }
        let response: MovieDiscoveryResponse
        if read.entry.isNegative {
            response = MovieDiscoveryResponse(kind: kind, results: [], generatedAt: read.entry.createdAt)
        } else {
            guard let payload = read.payload, payload.kind == kind else { return nil }
            response = payload
        }
        return MovieDiscoveryStoredResponse(response: response, freshness: freshness,
            freshUntil: read.entry.expiresAt, usableUntil: read.entry.staleUntil)
    }

    func fetchStoredResponse(kind: MovieDiscoveryShelfKind, transport: MovieDiscoveryTransport) async
        -> Result<MovieDiscoveryStoredResponse, MovieDiscoveryShelfFailure> {
        do {
            try Task.checkCancellation()
            let (response, incomplete) = try await fetchShelfResponse(kind: kind, transport: transport)
            try Task.checkCancellation()
            let date = dependencies.now()
            if incomplete {
                // In-memory only. Retry is explicit, never triggered by this deadline.
                let partial = MovieDiscoveryStoredResponse(response: response, freshness: nil,
                    freshUntil: date, usableUntil: date.addingTimeInterval(15 * 60), isPartial: true)
                return .failure(MovieDiscoveryShelfFailure(
                    message: "Einige Quellen konnten nicht geladen werden.", partial: partial))
            }
            let policy: TMDbMetadataCachePolicy = response.results.isEmpty ? .negativeRecommendations : .recommendations
            await cacheStore?.write(response, for: MovieDiscoveryCacheKey.cacheKey(kind: kind, transport: transport),
                policy: policy, now: date, isNegative: response.results.isEmpty)
            try Task.checkCancellation()
            let dates = policy.dates(now: date)
            return .success(MovieDiscoveryStoredResponse(response: response, freshness: .fresh,
                freshUntil: dates.expiresAt, usableUntil: dates.staleUntil))
        } catch {
            if isCancellation(error) {
                return .failure(MovieDiscoveryShelfFailure(message: "Abruf abgebrochen.", isCancellation: true))
            }
            return .failure(MovieDiscoveryShelfFailure(message: errorMessage(for: error)))
        }
    }
}
