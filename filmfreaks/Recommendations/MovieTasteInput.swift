import Foundation

nonisolated enum MovieTasteAudience: Equatable, Sendable {
    case club
    case member(UUID)
    case subset(Set<UUID>)

    func resolve(in current: Set<UUID>) -> Set<UUID> {
        switch self {
        case .club: return current
        case .member(let id): return current.contains(id) ? [id] : []
        case .subset(let ids): return current.intersection(ids)
        }
    }
}

nonisolated struct MovieTasteScope: Equatable, Sendable {
    let context: MovieRatingWriteContext
    let memberActivationID: UUID
}

/// No names, comments, display settings or cloud records cross this boundary.
nonisolated struct MovieTasteInput: Equatable, Sendable {
    let scope: MovieTasteScope
    let memberIDs: Set<UUID>
    let films: [UUID: MovieTasteFilm]
}

nonisolated struct MovieTasteFilm: Equatable, Sendable {
    let watchedDate: Date?
    let features: Set<MovieTasteFeature>
    let contributions: [UUID: MovieTasteContribution]
}

nonisolated enum MovieTasteOwnership: Equatable, Sendable {
    case reviewerID
    case uniqueLegacyName
}

nonisolated enum MovieTasteScoreSource: Equatable, Sendable {
    case fazit
    case criteria
    case unscored
}

nonisolated struct MovieTasteContribution: Equatable, Sendable {
    let ratingID: UUID
    let ownership: MovieTasteOwnership
    let updatedAt: Date?
    let value: Double?
    let source: MovieTasteScoreSource
    let criteria: [RatingCriterion: Int]

    init(_ rating: Rating, ownership: MovieTasteOwnership) {
        ratingID = rating.id
        self.ownership = ownership
        updatedAt = rating.updatedAt
        criteria = rating.scores.filter { $0.value > 0 }
        value = RatingCalculation.value(for: rating, displayMode: .fazitAverage)
        if rating.fazitScore != nil {
            source = .fazit
        } else {
            source = value == nil ? .unscored : .criteria
        }
    }
}
