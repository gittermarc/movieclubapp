import Foundation

nonisolated struct YearInReviewGenres: Equatable, Sendable {
    let filmCount: Int
    let coveredFilmCount: Int
    let frequencies: [YearInReviewFrequency<Int>]
    let mostFrequent: YearInReviewLeaders<YearInReviewFrequency<Int>>
}

/// Supply one film per local ID, from either a month or a member's slice.
nonisolated struct YearInReviewGenreCounter {
    private static let knownIDs = Set(MovieSelectionGenre.catalog.map(\.id))
    private var films = 0
    private var covered = 0
    private var counts: [Int: Int] = [:]

    mutating func record(_ film: YearInReviewFilm) {
        films += 1
        var matched = false
        // PR01 already resolved exact names only in the absence of positive IDs.
        for id in film.genreIDs where Self.knownIDs.contains(id) {
            counts[id, default: 0] += 1
            matched = true
        }
        if matched { covered += 1 }
    }

    func summary() -> YearInReviewGenres {
        let frequencies = counts.keys.sorted().map {
            YearInReviewFrequency(id: $0, filmCount: counts[$0, default: 0])
        }
        return YearInReviewGenres(
            filmCount: films, coveredFilmCount: covered, frequencies: frequencies,
            mostFrequent: YearInReviewFrequency<Int>.leaders(
                in: frequencies, ifEmpty: films == 0 ? .noFilms : .noKnownGenres
            )
        )
    }
}
