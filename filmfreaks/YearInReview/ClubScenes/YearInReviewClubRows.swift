import Foundation

/// A temporary pass over the already ordered PR03 rows. Only candidates for
/// a unique answer need comparability checks. No annual vote lists survive.
nonisolated struct YearInReviewClubRows {
    private let spread: [YearInReviewFilmEvidence]
    private let best: [YearInReviewFilmEvidence]
    private let genres: [Int]
    private let needsChoices: Bool
    private var motifs: [Int: [YearInReviewPosterFilm]] = [:]
    private(set) var count = 0
    private(set) var candidates: [YearInReviewPosterFilm] = []
    private(set) var disputes: [UUID: YearInReviewDispute] = [:]
    private(set) var awards: [UUID: YearInReviewAward] = [:]

    init(report: YearInReviewClubReport) {
        spread = report.mostDivisive.examples
        best = report.bestRated.examples
        genres = report.genres.mostFrequent.examples.map(\.id)
        needsChoices = report.mostDivisive.count == 1 && report.comparableFilmCount >= 3
    }

    mutating func append(
        film: YearInReviewFilm, poster: YearInReviewPosterFilm, checkpoint: () throws -> Void
    ) rethrows -> Bool {
        count += 1
        for genre in genres where film.genreIDs.contains(genre) {
            if motifs[genre, default: []].count < 3 { motifs[genre, default: []].append(poster) }
        }
        let dispute = spread.first { $0.filmID == film.id }
        let award = best.first { $0.filmID == film.id }
        if dispute != nil || award != nil {
            let evidence = YearInReviewFilmEvidence(film)
            if let dispute {
                guard evidence == dispute, let deviation = dispute.deviation,
                      deviation > YearInReviewClubRules.tolerance else { return false }
                let votes = dispute.individualCount <= 6 ? film.contributions.values.compactMap(\.value).sorted() : []
                disputes[film.id] = YearInReviewDispute(film: poster, deviation: deviation,
                                                        voteCount: dispute.individualCount, votes: votes)
            }
            if let award {
                guard evidence == award, let rating = award.rating, rating.isEligible else { return false }
                let nines = rating.voteCount == 3 && film.contributions.values.allSatisfy {
                    $0.source != rating.source || $0.value == 9
                }
                awards[film.id] = YearInReviewAward(film: poster, rating: rating, threeNines: nines)
            }
        }
        guard needsChoices, dispute == nil else { return true }
        // Criteria replacements count here even when a film's group rating
        // uses a single explicit verdict. A zero deviation also qualifies.
        var numbers = 0
        for row in film.contributions.values {
            try checkpoint()
            if row.value != nil { numbers += 1 }
            if numbers >= YearInReviewClubRules.minimumVotes {
                candidates.append(poster)
                break
            }
        }
        return true
    }

    /// Give every displayed genre a motif before filling further slots. A
    /// multi-genre film can be reused without spending another image request.
    func collage(for report: YearInReviewGenres) -> [YearInReviewGenreScene]? {
        let leaders = report.mostFrequent.examples
        var selected: [Int: [YearInReviewPosterFilm]] = [:]
        var distinct: Set<UUID> = []
        for slot in 0..<3 {
            for item in leaders {
                guard let choices = motifs[item.id], slot < choices.count else { continue }
                let film = choices[slot]
                guard distinct.count < 5 || distinct.contains(film.id) else { continue }
                distinct.insert(film.id)
                selected[item.id, default: []].append(film)
            }
        }
        var result: [YearInReviewGenreScene] = []
        for item in leaders {
            guard report.frequencies.contains(item), item.filmCount > 0,
                  let row = MovieSelectionGenre.catalog.first(where: { $0.id == item.id }),
                  let films = selected[item.id], films.count <= item.filmCount else { return nil }
            result.append(YearInReviewGenreScene(id: row.id, name: row.name,
                                                 filmCount: item.filmCount, films: films))
        }
        return result
    }
}
