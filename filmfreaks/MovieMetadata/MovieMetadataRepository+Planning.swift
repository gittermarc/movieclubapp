import Foundation

extension TMDbMetadataRepository {
    func cachedPlanningFacts(for movieID: Int, now: Date) async -> MovieSelectionCachedDetails {
        guard movieID > 0, let cacheStore else { return .init(status: .unavailable) }
        let full = await cacheStore.selectionDetails(for: movieID, now: now)
        let narrow: MovieSelectionCachedDetails
        do {
            guard let read = try await cacheStore.readRetainingBytes(
                MoviePlanningFacts.self, for: .planningFacts(movieID: movieID), now: now
            ) else { return full }
            guard let payload = read.payload, payload.movieID == movieID else { return .init(status: .failed) }
            narrow = .init(genreIDs: payload.genreIDs, runtimeMinutes: payload.runtimeMinutes,
                           status: Self.selectionStatus(read.freshness), cachedAt: read.entry.createdAt)
        } catch { return full.status == .fresh ? full : .init(status: .failed) }
        // Newer fresh narrow facts may supersede stale full details, never the
        // opposite. Equal freshness prefers available runtime, then genres,
        // then the newer successful observation; timestamps are never merged.
        if full.status == .fresh, narrow.status != .fresh { return full }
        if narrow.status == .fresh, full.status != .fresh { return narrow }
        if full.status.isUsable, full.status == narrow.status {
            // Keep a real source and its real timestamp. Missing runtime in a
            // later broad detail refresh must not discard an available narrow
            // observation; with equal runtime knowledge prefer known genres.
            let fullRuntimeKnown = (full.runtimeMinutes ?? 0) > 0
            let narrowRuntimeKnown = (narrow.runtimeMinutes ?? 0) > 0
            if fullRuntimeKnown != narrowRuntimeKnown { return fullRuntimeKnown ? full : narrow }
            if full.genreIDs.isEmpty != narrow.genreIDs.isEmpty { return full.genreIDs.isEmpty ? narrow : full }
        }
        if full.status.isUsable, (full.cachedAt ?? .distantPast) > (narrow.cachedAt ?? .distantPast) { return full }
        return narrow
    }

    func planningFacts(
        for movieID: Int, now: Date, needsGenres: Bool = true, needsRuntime: Bool = true,
        fetch: @Sendable (Int) async throws -> MoviePlanningFacts
    ) async throws -> MovieSelectionCachedDetails {
        guard movieID > 0 else { throw MoviePlanningCacheError.invalidEntry }
        guard let cacheStore else { throw MoviePlanningCacheError.unavailable }
        // A future/malformed narrow payload is protected against replacement.
        let narrow = try await cacheStore.readRetainingBytes(
            MoviePlanningFacts.self, for: .planningFacts(movieID: movieID), now: now
        )
        if let narrow, narrow.freshness == .fresh, let value = narrow.payload {
            guard value.movieID == movieID else { throw MoviePlanningCacheError.invalidEntry }
            return await cachedPlanningFacts(for: movieID, now: now)
        }
        let full = await cacheStore.selectionDetails(for: movieID, now: now)
        if full.status == .fresh,
           (!needsGenres || !full.genreIDs.isEmpty),
           (!needsRuntime || (full.runtimeMinutes ?? 0) > 0) { return full }
        try Task.checkCancellation()
        let payload = try await fetch(movieID)
        try Task.checkCancellation()
        guard payload.schemaVersion == 1, payload.movieID == movieID else { throw MoviePlanningCacheError.invalidEntry }
        try await cacheStore.writeVerified(payload, for: .planningFacts(movieID: movieID),
                                           policy: .movieDetails, now: now)
        return await cachedPlanningFacts(for: movieID, now: now)
    }

    func cachedPlanningProviders(for movieID: Int, regionCode: String, now: Date) async -> MoviePlanningProvidersResult {
        guard let region = MovieSelectionStreamingFilter(regionCode: regionCode).normalizedRegionCode, let cacheStore else {
            return .init(country: nil, outcome: .unknown, status: .unavailable, cachedAt: nil)
        }
        do {
            guard let read = try await cacheStore.readRetainingBytes(
                TMDbWatchProvidersCountry.self, for: .watchProviders(movieID: movieID, regionCode: region), now: now
            ) else { return .init(country: nil, outcome: .unknown, status: .missing, cachedAt: nil) }
            let status = Self.selectionStatus(read.freshness)
            if read.entry.isNegative && read.entry.providerResult != "successful-response-v1" {
                return .init(country: nil, outcome: .unknown, status: status, cachedAt: read.entry.createdAt)
            }
            if let marker = read.entry.providerResult, marker != "successful-response-v1" {
                return .init(country: nil, outcome: .unknown, status: .failed, cachedAt: read.entry.createdAt)
            }
            return .confirmed(read.payload, status: status, cachedAt: read.entry.createdAt,
                              expiresAt: read.entry.expiresAt)
        } catch { return .init(country: nil, outcome: .unknown, status: .failed, cachedAt: nil) }
    }

    func planningProviders(
        for movieID: Int, regionCode: String, now: Date,
        fetch: @Sendable (Int, String) async throws -> TMDbWatchProvidersCountry?
    ) async throws -> MoviePlanningProvidersResult {
        guard movieID > 0 else { throw MoviePlanningCacheError.invalidEntry }
        guard let region = MovieSelectionStreamingFilter(regionCode: regionCode).normalizedRegionCode else {
            throw MoviePlanningCacheError.invalidRegion
        }
        let cached = await cachedPlanningProviders(for: movieID, regionCode: region, now: now)
        if cached.isConfirmedFresh { return cached }
        guard cached.status != .failed else { throw MoviePlanningCacheError.readFailed }
        guard let cacheStore else { throw MoviePlanningCacheError.unavailable }
        try Task.checkCancellation()
        let country = try await fetch(movieID, region)
        try Task.checkCancellation()
        try await cacheStore.writeConfirmedProviders(country, movieID: movieID, regionCode: region, now: now)
        return .confirmed(country, status: .fresh, cachedAt: now)
    }

    private static func selectionStatus(_ freshness: TMDbMetadataCacheFreshness) -> MovieSelectionCacheStatus {
        switch freshness {
        case .fresh: return .fresh
        case .stale: return .stale
        case .expired: return .expired
        }
    }
}
