import Foundation

/// One per valid index in one opening. No suspension while reducing the COW
/// snapshot. A cancelled traversal can resume, but cannot return partial rows.
actor YearInReviewImageCatalog {
    private let index: YearInReviewIndex
    private var watched: [Movie]?
    private var cursor = 0
    private var rows: [UUID: YearInReviewImageEvidence] = [:]

    init(index: YearInReviewIndex, watched: [Movie]) {
        self.index = index
        self.watched = watched
    }

    func evidence(
        for filmIDs: Set<UUID>, year: Int, perspective: YearInReviewPerspective,
        memberID: UUID? = nil, month: Int? = nil, personID: Int? = nil,
        role: YearInReviewCreditRole? = nil,
        didVisit: (@Sendable () throws -> Void)? = nil
    ) throws -> [UUID: YearInReviewImageEvidence] {
        guard role == nil || (perspective == .personal && personID != nil) else { return [:] }
        let query = YearInReviewImageQuery(filmIDs: filmIDs, year: year, perspective: perspective,
                                           memberID: memberID, month: month)
        let allowed = try query.allowed(in: index) { try Task.checkCancellation() }
        guard !allowed.isEmpty else { return [:] }

        try prepare(didVisit: didVisit)
        var result: [UUID: YearInReviewImageEvidence] = [:]
        for id in allowed {
            try Task.checkCancellation()
            guard let row = rows[id] else { continue }
            if let personID {
                guard index.films[id]?.hasCredit(personID, role: role) == true else { continue }
                result[id] = row.includingPerson(personID, role: role)
            } else {
                result[id] = row
            }
        }
        try Task.checkCancellation()
        return result
    }

    private func prepare(didVisit: (@Sendable () throws -> Void)?) throws {
        guard let watched else { return }
        while cursor < watched.count {
            try Task.checkCancellation()
            let movie = watched[cursor]
            // The index has already checked uniqueness, group, backlog and date.
            if index.films[movie.id] != nil, !index.undatedFilmIDs.contains(movie.id) {
                rows[movie.id] = YearInReviewImageEvidence(
                    filmID: movie.id, posterPath: movie.posterPath, tmdbID: movie.tmdbId
                )
            }
            cursor += 1
            try didVisit?()
        }
        self.watched = nil
    }
}
