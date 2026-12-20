import Foundation

/// Internal feedback only. Counts describe the projected rows and reveal nothing about skipped lists.
nonisolated struct CollectionExportReview: Equatable, Sendable {
    let filmCount: Int
    let filmsWithRatings: Int
    let ratingCount: Int
    let excludedBacklogRatings: Bool
    let reducedToFilmsOnly: Bool
    let hasAmbiguousOwnRatings: Bool
}

/// Only document is input to a future encoder. Never encode the preview feedback.
nonisolated struct CollectionExportProjection: Equatable, Sendable {
    let document: CollectionExportDocument
    let review: CollectionExportReview
}
