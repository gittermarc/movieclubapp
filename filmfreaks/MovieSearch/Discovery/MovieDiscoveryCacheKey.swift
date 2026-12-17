//
//  MovieDiscoveryCacheKey.swift
//  filmfreaks
//

import Foundation

nonisolated enum MovieDiscoveryCacheKey {
    static func cacheKey(kind: MovieDiscoveryShelfKind, request: MovieDiscoveryRequest) -> TMDbMetadataCacheKey {
        cacheKey(kind: kind, transport: request.transport(for: kind))
    }

    static func cacheKey(kind: MovieDiscoveryShelfKind, transport: MovieDiscoveryTransport) -> TMDbMetadataCacheKey {
        TMDbMetadataCacheKey.discoveryShelf(
            kind: kind.rawValue,
            regionCode: transport.regionCode,
            variant: variant(for: kind, transport: transport)
        )
    }

    private static func variant(for kind: MovieDiscoveryShelfKind, transport: MovieDiscoveryTransport) -> String? {
        switch kind {
        case .personalizedRecommendations:
            let seedIDs = transport.seedIDs.map(String.init)
            guard !seedIDs.isEmpty else { return "no-seeds" }
            return "seeds-" + seedIDs.joined(separator: "-")
        case .preferredProviders:
            let ids = transport.preferredProviderIDs.map(String.init)
            guard !ids.isEmpty else { return "no-providers" }
            return "providers-" + ids.joined(separator: "-") + "-flatrate-free-ads"
        case .trending:
            return TMDbTrendingTimeWindow.week.rawValue
        case .topRated, .popular, .nowPlaying:
            return nil
        }
    }
}
