import Foundation

/// Short-lived, copy-on-write inputs from one completed publication.
/// Capture never walks the movie lists or resolves a rating.
nonisolated struct YearInReviewSource: Sendable {
    let scope: MovieTasteScope
    let libraryRevision: UInt64
    private let watched: [Movie]
    private let backlog: [Movie]
    private let members: [User]

    @MainActor
    static func capture(
        movies: MovieStore, users: UserStore, expected: MovieRatingWriteContext,
        memberActivationID: UUID
    ) -> Self? {
        // Share the entire read gate, including repair and both restore errors.
        // Its recommendation input would discard movies without contributions.
        guard let authorized = MovieTasteSource.capture(
            movies: movies, users: users, expected: expected, memberActivationID: memberActivationID
        ) else { return nil }
        return Self(scope: authorized.scope, memberGroupID: users.currentGroupId,
                    libraryRevision: movies.libraryRevision, watched: movies.movies,
                    backlog: movies.backlogMovies, members: users.users)
    }

    /// The roster may change without a new group activation or library revision.
    @MainActor
    func isCurrent(movies: MovieStore, users: UserStore) -> Bool {
        guard movies.libraryRevision == libraryRevision,
              MovieTasteSource.capture(movies: movies, users: users, expected: scope.context,
                                       memberActivationID: scope.memberActivationID) != nil else {
            return false
        }
        return users.users == members
    }

    /// Pure boundary for arrays already bound to this activation.
    init?(
        scope: MovieTasteScope, memberGroupID: String?, libraryRevision: UInt64,
        watched: [Movie], backlog: [Movie], members: [User]
    ) {
        guard RatingDraftKey.canonicalGroupId(scope.context.groupId)
                == RatingDraftKey.canonicalGroupId(memberGroupID) else { return nil }
        self.scope = scope
        self.libraryRevision = libraryRevision
        self.watched = watched
        self.backlog = backlog
        self.members = members
    }

    /// For local display only. Ambiguous identities have no label.
    var directory: YearInReviewDirectory { YearInReviewDirectory(members: members) }

    var memberDisplayNames: [UUID: String] {
        Dictionary(grouping: members, by: \.id).compactMapValues { rows in
            rows.count == 1 ? rows.first?.name : nil
        }
    }

    /// Only requested by an explicit scene job after the opening's live checks.
    /// The catalog shares the current array storage until its first complete pass.
    func imageCatalog(for index: YearInReviewIndex) -> YearInReviewImageCatalog? {
        guard scope == index.scope, libraryRevision == index.libraryRevision else { return nil }
        return YearInReviewImageCatalog(index: index, watched: watched)
    }

    /// Only the detached quiz projection uses these transient comparisons.
    /// No path enters the annual index or survives in a scene or card.
    func quizArtwork(for ids: Set<UUID>, checkpoint: () throws -> Void) rethrows -> [UUID: YearInReviewQuizArtwork] {
        guard !ids.isEmpty else { return [:] }
        var matches: [UUID: YearInReviewQuizArtwork] = [:]
        for movie in watched {
            try checkpoint()
            guard ids.contains(movie.id) else { continue }
            matches[movie.id] = YearInReviewQuizArtwork(
                posterPath: YearInReviewImagePath.checked(movie.posterPath)?.lowercased(),
                tmdbID: movie.tmdbId.flatMap { $0 > 0 ? $0 : nil }
            )
            if matches.count == ids.count { break }
        }
        return matches
    }

    func index(calendar: YearInReviewCalendar) -> YearInReviewIndex {
        index(calendar: calendar, checkpoint: {})
    }

    func index(
        calendar: YearInReviewCalendar, checkpoint: () throws -> Void
    ) rethrows -> YearInReviewIndex {
        // Establish uniqueness before inspecting group, dates or reviewers.
        var counts: [UUID: Int] = [:]
        for movie in watched {
            try checkpoint()
            counts[movie.id, default: 0] += 1
        }
        for movie in backlog {
            try checkpoint()
            counts.removeValue(forKey: movie.id)
        }

        let group = RatingDraftKey.canonicalGroupId(scope.context.groupId)
        var reviewers = MovieTasteReviewerIndex(members: members, groupID: scope.context.groupId)
        let currentPeriods = calendar.periods(for: calendar.currentYear)
        var years = [calendar.currentYear: YearInReviewSlice()]
        var previousToDate = YearInReviewSlice()
        var films: [UUID: YearInReviewFilm] = [:]
        var undated: Set<UUID> = []
        var future: Set<UUID> = []
        for movie in watched {
            try checkpoint()
            guard counts[movie.id] == 1 else { continue }
            let origin = RatingDraftKey.canonicalGroupId(movie.groupId)
            guard origin == nil || origin == group else { continue }

            let placement = calendar.placement(of: movie.watchedDate)
            guard placement != .future else {
                future.insert(movie.id)
                continue
            }
            let film = YearInReviewFilm(movie: movie, reviewers: &reviewers)
            films[film.id] = film
            guard case .dated(let year, let month) = placement else {
                undated.insert(film.id)
                continue
            }
            years[year, default: YearInReviewSlice()].insert(film, month: month)
            // Only the current year requires a second, truncated reference slice.
            if year == calendar.currentYear - 1, let date = film.watchedDate,
               currentPeriods?.previous.contains(date) == true {
                previousToDate.insert(film, month: month)
            }
        }
        return YearInReviewIndex(
            scope: scope, libraryRevision: libraryRevision, memberIDs: reviewers.memberIDs,
            calendar: calendar, films: films, undatedFilmIDs: undated, futureFilmIDs: future,
            years: years, previousToDate: previousToDate
        )
    }
}
