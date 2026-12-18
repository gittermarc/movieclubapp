//
//  MovieDiscoveryRequest.swift
//  filmfreaks
//

import Foundation

nonisolated struct MovieDiscoveryRequest: Equatable, Sendable {
    let existingWatched: [Movie]
    let existingBacklog: [Movie]
    let localWatchedKeys: Set<String>
    let localBacklogKeys: Set<String>
    let regionCode: String?
    let preferredProviderIDs: Set<Int>
    let limitPerShelf: Int
    let seedPlan: MovieDiscoverySeedPlan
    private let orderedProviderIDs: [Int]

    init(
        existingWatched: [Movie],
        existingBacklog: [Movie],
        localWatchedKeys: Set<String>,
        localBacklogKeys: Set<String>,
        regionCode: String?,
        preferredProviderIDs: Set<Int> = [],
        limitPerShelf: Int = 12,
        seedPlan: MovieDiscoverySeedPlan? = nil
    ) {
        self.existingWatched = existingWatched
        self.existingBacklog = existingBacklog
        self.localWatchedKeys = localWatchedKeys
        self.localBacklogKeys = localBacklogKeys
        self.regionCode = regionCode.flatMap { WatchProvidersRegionSettings.normalizedRegionCode($0) }
        self.preferredProviderIDs = Set(preferredProviderIDs.filter { $0 > 0 })
        self.limitPerShelf = max(1, limitPerShelf)
        self.seedPlan = seedPlan ?? MovieDiscoverySeedPlan(watched: existingWatched)
        self.orderedProviderIDs = self.preferredProviderIDs.sorted()
    }

    func transport(for kind: MovieDiscoveryShelfKind) -> MovieDiscoveryTransport {
        switch kind {
        case .personalizedRecommendations:
            return MovieDiscoveryTransport(seedIDs: seedPlan.ids)
        case .preferredProviders:
            return MovieDiscoveryTransport(regionCode: regionCode, preferredProviderIDs: orderedProviderIDs)
        case .nowPlaying:
            return MovieDiscoveryTransport(regionCode: regionCode)
        case .trending, .topRated, .popular:
            return MovieDiscoveryTransport()
        }
    }
}

/// Shared work carries just the public parameters for one shelf. Only a
/// normalized request can produce this value. Titles stay with the consumer.
nonisolated struct MovieDiscoveryTransport: Equatable, Sendable {
    let seedIDs: [Int]
    let regionCode: String?
    let preferredProviderIDs: [Int]

    fileprivate init(seedIDs: [Int] = [], regionCode: String? = nil, preferredProviderIDs: [Int] = []) {
        self.seedIDs = seedIDs
        self.regionCode = regionCode
        self.preferredProviderIDs = preferredProviderIDs
    }
}
