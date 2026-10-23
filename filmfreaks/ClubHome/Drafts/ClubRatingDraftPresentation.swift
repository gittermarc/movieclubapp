import Foundation

/// Joins existing Home values with the window's catalog. No I/O or contribution
/// calculation is performed here; missing IDs/counts remain Home's authority.
nonisolated struct ClubRatingDraftPresentation: Sendable {
    nonisolated struct Row: Identifiable, Sendable {
        let movie: Movie
        let summary: RatingDraftSummary
        let isSubmittedChange: Bool
        let selection: ClubRatingDraftSelection?
        var id: UUID { movie.id }
    }

    let status: RatingDraftCatalogSnapshot.Status
    let rows: [Row]
    let missingPreview: [Movie]
    let missingDraftCount: Int

    var resumable: [Row] { rows.filter { $0.selection != nil } }
    var preview: [Row] { Array(resumable.prefix(3)) }
    var problems: [Row] { rows.filter { if case .failed = $0.summary.status { return true }; return false } }
    var showsAllDrafts: Bool { resumable.count > 3 || rows.count > 3 }

    static func project(home: ClubHomeSnapshot, catalog: RatingDraftCatalogSnapshot,
                        movies: [Movie]) -> Self {
        guard home.sourceState.isCollectionAvailable, let scope = catalog.scope,
              catalog.status != .unavailable,
              ClubRatingDraftSelection.matches(context: home.context, scope: scope) else {
            return Self(status: .unavailable, rows: [], missingPreview: home.missingRatingPreview,
                        missingDraftCount: 0)
        }
        let currentMovies = Dictionary(movies.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let rows = catalog.summaries.compactMap { summary -> Row? in
            guard scope.allowedMovieIDs.contains(summary.key.movieId),
                  summary.key.groupId == scope.groupId, summary.key.reviewerId == scope.reviewerId,
                  let movie = currentMovies[summary.key.movieId] else { return nil }
            return Row(movie: movie, summary: summary,
                isSubmittedChange: home.context.personalRatingContext.status(in: movie) == .submitted,
                selection: ClubRatingDraftSelection(context: home.context, catalog: catalog, summary: summary))
        }.sorted {
            if $0.summary.updatedAt != $1.summary.updatedAt {
                return ($0.summary.updatedAt ?? .distantPast) > ($1.summary.updatedAt ?? .distantPast)
            }
            return $0.id.uuidString < $1.id.uuidString
        }
        let draftIDs = Set(rows.filter { $0.selection != nil }.map(\.id))
        let missingIDs = home.missingRatingMovieIDs
        let preview = missingIDs.filter { !draftIDs.contains($0) }.prefix(3).compactMap { currentMovies[$0] }
        return Self(status: catalog.status, rows: rows, missingPreview: preview,
                    missingDraftCount: missingIDs.filter { draftIDs.contains($0) }.count)
    }
}
