import Foundation

nonisolated extension MovieDiscoveryShelfLoader.Subscription {
    /// Resolve this consumer's fallback at delivery. An earlier disk hit may
    /// since have expired or been evicted. A negative hit cannot hide new cards.
    func delivery(for kind: MovieDiscoveryShelfKind,
                  result: Result<MovieDiscoveryStoredResponse, MovieDiscoveryShelfFailure>,
                  fallback: MovieDiscoveryStoredResponse?,
                  now: @Sendable () async -> Date) async -> MovieDiscoveryShelfEvent {
        switch result {
        case .success(let stored):
            let projected = await stored.neutralValue(for: request)
            let date = await now()
            guard stored.response.kind == kind, let value = projected.at(date) else {
                return .failed(kind, message: "Diese Reihe ist nicht mehr verfügbar.", fallback: previous[kind]?.at(date))
            }
            if stored.isPartial {
                return .partial(value, message: "Einige Quellen konnten nicht geladen werden.")
            }
            return .loaded(value)
        case .failure(let failure):
            if failure.isCancellation { return .cancelled(kind) }
            var projected: MovieDiscoveryShelfValue?
            if let fallback, fallback.response.kind == kind, !fallback.isPartial {
                projected = await fallback.neutralValue(for: request)
            }
            let date = await now()
            let cached = projected?.at(date)
            let positive = cached?.shelf.hasVisibleContent == true ? cached : previous[kind]?.at(date)
            if let positive {
                return .failed(kind, message: failure.message, fallback: positive)
            }
            if let partial = failure.partial, partial.isPartial, partial.response.kind == kind,
               !partial.response.results.isEmpty {
                let temporary = await partial.neutralValue(for: request)
                let deliveryDate = await now()
                if let value = temporary.at(deliveryDate) {
                    return .partial(value, message: failure.message)
                }
                return .failed(kind, message: failure.message, fallback: cached?.at(deliveryDate))
            }
            return .failed(kind, message: failure.message, fallback: cached)
        }
    }
}
