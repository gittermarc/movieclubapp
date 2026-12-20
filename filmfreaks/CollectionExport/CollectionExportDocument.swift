import Foundation

/// The complete v1 allowlist for both encoders. No source model or execution context.
nonisolated struct CollectionExportDocument: Equatable, Sendable {
    let schemaVersion: Int
    let exportedAt: String
    let timeZone: String
    let selection: CollectionExportSelection
    let films: [CollectionExportFilm]
}

nonisolated enum CollectionExportMovies: String, CaseIterable, Sendable {
    case both, watched, backlog
}

nonisolated enum CollectionExportRatings: String, CaseIterable, Sendable {
    case none, mine, all
}

nonisolated struct CollectionExportSelection: Equatable, Sendable {
    let movies: CollectionExportMovies
    let ratings: CollectionExportRatings
    let backlogRatings: Bool
    let reviewerNames: Bool
    let comments: Bool
    let locations: Bool
}

nonisolated enum CollectionExportList: String, Sendable {
    case watched, backlog
}

nonisolated struct CollectionExportFilm: Equatable, Sendable {
    let filmKey: String
    let list: CollectionExportList
    let title: String
    let year: String
    let tmdbId: Int?
    let watchedDate: String?
    let watchedDay: String?
    let watchedLocation: String?
    let addedAt: String?
    let genres: [String]?
    let directors: [String]?
    let cast: [String]?
    let ratings: [CollectionExportRating]
}

nonisolated struct CollectionExportRating: Equatable, Sendable {
    let ratingKey: String
    let profileKey: String?
    let reviewerName: String?
    let updatedAt: String?
    let fazitScore: Int?
    let scores: CollectionExportScores
    let comment: String?
}

/// Explicit order for CSV. Missing, zero and historically out-of-range values are distinct.
nonisolated struct CollectionExportScores: Equatable, Sendable {
    let action: Int?
    let suspense: Int?
    let emotion: Int?
    let humor: Int?
    let music: Int?
    let ambition: Int?
    let erotic: Int?
}
