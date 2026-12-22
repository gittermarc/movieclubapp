import Foundation

/// Local display candidates only. A path or TMDb ID does not imply a cached image.
nonisolated struct YearInReviewImageEvidence: Equatable, Sendable {
    let filmID: UUID
    let posterPath: String?
    let tmdbID: Int?
    private(set) var castIDs: Set<Int>
    private(set) var directorID: Int?

    init(filmID: UUID, posterPath: String?, tmdbID: Int?, castIDs: Set<Int> = []) {
        self.filmID = filmID
        self.posterPath = YearInReviewImagePath.checked(posterPath)
        self.tmdbID = tmdbID.flatMap { $0 > 0 ? $0 : nil }
        self.castIDs = castIDs
    }

    /// A poster never needs the cast. A portrait needs just one indexed ID.
    func includingPerson(_ id: Int, role: YearInReviewCreditRole? = nil) -> Self {
        var result = self
        result.castIDs = role == .directors ? [] : [id]
        result.directorID = role == .directors ? id : nil
        return result
    }

    func includesPerson(_ id: Int) -> Bool {
        id > 0 && (castIDs.contains(id) || directorID == id)
    }
}

nonisolated extension YearInReviewFilm {
    /// PR01's local-only requests without a role still require a cast credit.
    func hasCredit(_ id: Int, role: YearInReviewCreditRole?) -> Bool {
        id > 0 && (role == .directors ? directors[id] != nil : cast[id] != nil)
    }
}

/// Probe only the requested IDs, even for a very large year. Personal examples
/// in the report are deliberately incomplete and cannot authorize a scene.
nonisolated struct YearInReviewImageQuery: Sendable {
    let filmIDs: Set<UUID>
    let year: Int
    let perspective: YearInReviewPerspective
    let memberID: UUID?
    let month: Int?

    func allowed(in index: YearInReviewIndex, checkpoint: () throws -> Void) rethrows -> Set<UUID> {
        try checkpoint()
        guard let selected = index.selection(for: year)?.selected else { return [] }
        let audience: Set<UUID>
        switch perspective {
        case .club:
            guard memberID == nil else { return [] }
            audience = selected.filmIDs
        case .personal:
            guard let memberID, index.memberIDs.contains(memberID),
                  let own = selected.byMember[memberID] else { return [] }
            audience = own
        }

        var allowed: Set<UUID> = []
        for id in filmIDs {
            try checkpoint()
            guard audience.contains(id) else { continue }
            if let month, selected.byMonth[month]?.contains(id) != true { continue }
            allowed.insert(id)
        }
        return allowed
    }
}
