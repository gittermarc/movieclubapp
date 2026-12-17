import Foundation

nonisolated struct MovieDiscoveryCandidate: Sendable {
    let result: TMDbMovieResult
    let origins: [MovieDiscoveryOrigin]
    let genres: [Int]
}

nonisolated struct MovieLocalCandidate: Sendable {
    let id: UUID
    let features: Set<MovieTasteFeature>

    init(_ movie: Movie) {
        id = movie.id
        features = MovieTasteFeature.extract(from: movie)
    }
}

/// Only an unambiguous watched UUID may lend its evidence to a public seed.
nonisolated struct MovieRecommendationSeeds: Equatable, Sendable {
    let localIDs: [Int: UUID]
    private let groups: Set<String>

    init(_ request: MovieDiscoveryRequest) {
        let plan = Set(request.seedPlan.ids)
        var occupied = Set(request.existingBacklog.map(\.id))
        var ambiguous = Set<UUID>()
        var seen = Set<Int>()
        var seeds: [Int: UUID] = [:]
        var groups = Set<String>()
        for movie in request.existingWatched {
            if !occupied.insert(movie.id).inserted { ambiguous.insert(movie.id) }
            guard let id = movie.tmdbId, plan.contains(id) else { continue }
            if let group = RatingDraftKey.canonicalGroupId(movie.groupId) { groups.insert(group) }
            guard seen.insert(id).inserted else {
                seeds.removeValue(forKey: id)
                continue
            }
            seeds[id] = movie.id
        }
        localIDs = seeds.filter { !ambiguous.contains($0.value) }
        self.groups = groups
    }

    /// Reject explicit scope conflicts even for genre matches. The owner
    /// must still verify activation, including for legacy movies with no group.
    func accepts(_ taste: MovieTasteResult) -> Bool {
        let group = RatingDraftKey.canonicalGroupId(taste.scope.context.groupId)
        return groups.allSatisfy { $0 == group }
    }
}

/// Project the full PR02 response before any card limit. No collection,
/// local titles, subscription, freshness or provider preferences survive here.
nonisolated struct MovieRecommendationPool: Sendable {
    let candidates: [MovieDiscoveryCandidate]
    let seeds: MovieRecommendationSeeds?
    let limit: Int

    init(_ response: MovieDiscoveryResponse, request: MovieDiscoveryRequest,
         hiddenIDs: Set<Int> = [], currentMovie: Movie? = nil, currentMovieID: Int? = nil) {
        let personal = response.kind == .personalizedRecommendations
        let index = MovieDiscoveryMembershipIndex(request, currentMovie: currentMovie)
        let checked = response.validated(for: request.seedPlan.ids)
        let byFilm = Dictionary(grouping: checked.origins ?? [], by: \.movieID)
        var excluded = Set<Int>()
        if personal {
            excluded = Set(hiddenIDs.filter { $0 > 0 })
            for variant in checked.titleVariants ?? [] where index.isKnown(variant) {
                excluded.insert(variant.movieID)
            }
            // Legacy arrays can themselves contain multiple presentations.
            for result in checked.results where result.isValidDiscoveryCandidate && index.isKnown(result) {
                excluded.insert(result.id)
            }
        }

        var seen = Set<Int>()
        var eligible: [MovieDiscoveryCandidate] = []
        for result in checked.results {
            guard result.id != currentMovieID, !excluded.contains(result.id) else { continue }
            if personal && !result.isValidDiscoveryCandidate { continue }
            guard seen.insert(result.id).inserted else { continue }
            if !personal && index.isKnown(result) { continue }
            let origins = byFilm[result.id] ?? []
            let genres = origins.isEmpty ? [] : Set((result.genre_ids ?? []).filter { $0 > 0 }).sorted()
            eligible.append(MovieDiscoveryCandidate(result: result, origins: origins, genres: genres))
        }
        candidates = eligible
        seeds = byFilm.isEmpty ? nil : MovieRecommendationSeeds(request)
        limit = request.limitPerShelf
    }
}
