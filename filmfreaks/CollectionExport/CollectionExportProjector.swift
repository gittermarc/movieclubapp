import Foundation

nonisolated enum CollectionExportProjector {
    /// Only PR01 can create the validated inventory. No store, file or service reads here.
    @concurrent
    static func project(
        _ inventory: CollectionExportInventory, options: CollectionExportOptions,
        time: CollectionExportTime
    ) async throws -> CollectionExportProjection {
        try Task.checkCancellation()
        // Resolve consent before inspecting even the roster or a backlog contribution.
        let selection = try options.resolved()
        var builder = try CollectionExportBuilder(inventory: inventory, selection: selection, time: time)
        if selection.movies != .backlog {
            try builder.append(inventory.watched, list: .watched)
        }
        if selection.movies != .watched {
            try builder.append(inventory.backlog, list: .backlog)
        }
        try Task.checkCancellation()
        return try builder.finish(options: options)
    }
}

/// A short-lived value owned by a single projection. Only emitted positions receive keys.
private nonisolated struct CollectionExportBuilder {
    private let selection: CollectionExportSelection
    private let time: CollectionExportTime
    private let personal: User?
    private var reviewers: CollectionExportReviewers
    private var keys = CollectionExportKeys()
    private var films: [CollectionExportFilm] = []
    private var filmsWithRatings = 0
    private var ambiguous = false

    init(
        inventory: CollectionExportInventory, selection: CollectionExportSelection, time: CollectionExportTime
    ) throws {
        self.selection = selection
        self.time = time
        let reviewers = CollectionExportReviewers(
            members: selection.ratings == .none ? [] : inventory.members,
            groupID: inventory.validity.context.groupId
        )
        self.reviewers = reviewers
        personal = selection.ratings == .mine ? try reviewers.currentProfile(inventory.selectedUser) : nil
    }

    mutating func append(_ movies: [Movie], list: CollectionExportList) throws {
        let includeRatings = selection.ratings != .none && (list == .watched || selection.backlogRatings)
        let includeLocation = list == .watched && selection.locations
        for movie in movies {
            try Task.checkCancellation()
            let rows = includeRatings ? try projectRatings(movie.ratings) : []
            if !rows.isEmpty { filmsWithRatings += 1 }
            let film = CollectionExportFilm(
                filmKey: CollectionExportKeys.film(number: films.count + 1), list: list,
                title: movie.title, year: movie.year, tmdbId: movie.tmdbId.flatMap { $0 > 0 ? $0 : nil },
                watchedDate: try movie.watchedDate.map(time.instant),
                watchedDay: try movie.watchedDate.map(time.day),
                watchedLocation: includeLocation ? movie.watchedLocation : nil,
                addedAt: try movie.addedAt.map(time.instant), genres: movie.genres,
                directors: movie.directors?.map(\.name), cast: movie.cast?.map(\.name), ratings: rows
            )
            films.append(film)
        }
    }

    private mutating func projectRatings(_ ratings: [Rating]) throws -> [CollectionExportRating] {
        let attribution = try reviewers.resolve(ratings, personal: personal)
        if attribution.hasAmbiguousOwnRatings { ambiguous = true }
        var result: [CollectionExportRating] = []
        for (index, row) in ratings.enumerated() {
            try Task.checkCancellation()
            let owner = attribution.owners[index]
            if let personal, owner != personal.id { continue }
            let scores = CollectionExportScores(
                action: row.scores[.action], suspense: row.scores[.suspense], emotion: row.scores[.emotion],
                humor: row.scores[.humor], music: row.scores[.music], ambition: row.scores[.ambition],
                erotic: row.scores[.erotic]
            )
            result.append(CollectionExportRating(
                ratingKey: keys.nextRating(), profileKey: keys.profile(for: owner),
                reviewerName: selection.reviewerNames ? row.reviewerName : nil,
                updatedAt: try row.updatedAt.map(time.instant), fazitScore: row.fazitScore,
                scores: scores, comment: selection.comments ? row.comment : nil
            ))
        }
        return result
    }

    func finish(options: CollectionExportOptions) throws -> CollectionExportProjection {
        let document = CollectionExportDocument(
            schemaVersion: 1, exportedAt: try time.instant(time.exportedAt),
            timeZone: time.timeZone.identifier, selection: selection, films: films
        )
        let review = CollectionExportReview(
            filmCount: films.count, filmsWithRatings: filmsWithRatings, ratingCount: keys.ratingCount,
            excludedBacklogRatings: options.excludedBacklogRatings, reducedToFilmsOnly: options.reducedToFilmsOnly,
            hasAmbiguousOwnRatings: ambiguous
        )
        return CollectionExportProjection(document: document, review: review)
    }
}
