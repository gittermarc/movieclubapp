import Foundation

/// The narrow /movie/{id} result has its own cache namespace. It must never be
/// decoded as, or written over, the much larger TMDbMovieDetails payload.
nonisolated struct MoviePlanningFacts: Codable, Equatable, Sendable {
    let schemaVersion: Int
    let movieID: Int
    let genreIDs: Set<Int>
    let runtimeMinutes: Int?

    init(movieID: Int, genreIDs: Set<Int>, runtimeMinutes: Int?) {
        schemaVersion = 1
        self.movieID = movieID
        self.genreIDs = Set(genreIDs.filter { $0 > 0 })
        self.runtimeMinutes = runtimeMinutes.flatMap { $0 > 0 ? $0 : nil }
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decode(Int.self, forKey: .schemaVersion)
        guard schemaVersion == 1 else { throw MoviePlanningCacheError.unsupportedVersion }
        movieID = try c.decode(Int.self, forKey: .movieID)
        guard movieID > 0 else { throw MoviePlanningCacheError.invalidEntry }
        genreIDs = Set(try c.decode(Set<Int>.self, forKey: .genreIDs).filter { $0 > 0 })
        runtimeMinutes = try c.decodeIfPresent(Int.self, forKey: .runtimeMinutes).flatMap { $0 > 0 ? $0 : nil }
    }
}

nonisolated enum MoviePlanningCacheError: Error, Sendable {
    case unsupportedVersion, invalidEntry, readFailed, writeNotVerified, unavailable, invalidRegion
}

nonisolated enum MoviePlanningProviderOutcome: Equatable, Sendable {
    case offers, noOffers, unknown
}

/// PR-12 boundary: a stale/unknown outcome cannot authoritatively exclude a
/// candidate. A thrown request error is never converted to noOffers.
nonisolated struct MoviePlanningProvidersResult: Sendable {
    let country: TMDbWatchProvidersCountry?
    let outcome: MoviePlanningProviderOutcome
    let status: MovieSelectionCacheStatus
    let cachedAt: Date?
    let expiresAt: Date?

    init(country: TMDbWatchProvidersCountry?, outcome: MoviePlanningProviderOutcome,
         status: MovieSelectionCacheStatus, cachedAt: Date?, expiresAt: Date? = nil) {
        self.country = country
        self.outcome = outcome
        self.status = status
        self.cachedAt = cachedAt
        // Injected and legacy positive readers retain their policy boundary;
        // strict repository reads pass the actual persisted expiry below.
        self.expiresAt = expiresAt ?? cachedAt.map {
            $0.addingTimeInterval(country == nil
                ? TMDbMetadataCachePolicy.negativeWatchProviders.freshDuration
                : TMDbMetadataCachePolicy.watchProviders.freshDuration)
        }
    }

    var isConfirmedFresh: Bool { status == .fresh && outcome != .unknown }

    static func confirmed(_ country: TMDbWatchProvidersCountry?, status: MovieSelectionCacheStatus,
                          cachedAt: Date, expiresAt: Date? = nil) -> Self {
        let hasOffers = country.map {
            !($0.flatrate ?? []).isEmpty || !($0.ads ?? []).isEmpty || !($0.free ?? []).isEmpty
                || !($0.rent ?? []).isEmpty || !($0.buy ?? []).isEmpty
        } ?? false
        return .init(country: country, outcome: hasOffers ? .offers : .noOffers,
                     status: status, cachedAt: cachedAt, expiresAt: expiresAt)
    }
}
