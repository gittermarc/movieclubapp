import Foundation

nonisolated enum MovieRecommendationPerspective: Hashable, Sendable {
    case club, personal
}

nonisolated enum MoviePersonalRecommendationIssue: Equatable, Sendable {
    case missingProfile, missingSeeds
}

/// Local to the displayed club row. No rating, name or store is retained.
nonisolated struct MovieSearchClubCards: Equatable, Sendable {
    let publication: UUID?
    let plan: MovieDiscoverySeedPlan
    let mode: MovieRecommendationMode
    let perspective: MovieRecommendationPerspective
    let generation: UUID
    let personalIssue: MoviePersonalRecommendationIssue?
    let feedbackRevision: UUID?
    let awaitingFeedback: Bool
}

nonisolated enum MovieSearchDiscoveryAction: Equatable, Sendable {
    case detail, similar, watched, backlog, hide
}

/// An action and its explanation must refer to the same row and presentation.
/// The same TMDb movie in another row has no access to the club's evidence.
nonisolated struct MovieSearchDiscoveryItem: Equatable, Sendable {
    let result: TMDbMovieResult
    let kind: MovieDiscoveryShelfKind
    let club: MovieSearchClubCards?
    let explanation: MovieSearchClubExplanation?

    init(_ result: TMDbMovieResult, row: MovieDiscoveryShelfState, club: MovieSearchClubCards?) {
        self.result = result
        kind = row.kind
        guard row.kind == .personalizedRecommendations, let club,
              let value = row.value, value.shelf.kind == row.kind,
              value.shelf.results.contains(result) else {
            self.club = nil
            explanation = nil
            return
        }
        self.club = club
        let ranked = value.rankedRecommendations?.first { $0.result == result }
        let verified = ranked.flatMap { entry -> MovieRankedDiscovery? in
            let origins = entry.reasons.compactMap { reason -> MovieDiscoveryOrigin? in
                guard case .source(let source) = reason else { return nil }
                return source.origin
            }
            guard !origins.isEmpty, origins.allSatisfy({ $0.movieID == result.id }),
                  Set(origins) == Set(value.shelf.origins.filter { $0.movieID == result.id }) else { return nil }
            return entry
        }
        explanation = MovieSearchClubExplanation(ranked: verified, plan: club.plan,
                                                 perspective: club.perspective)
    }
}
