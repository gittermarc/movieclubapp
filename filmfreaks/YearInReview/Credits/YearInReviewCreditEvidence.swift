import Foundation

/// One accumulator per role. The report owns the complete tie count. This
/// second pass looks up only its displayed IDs, even on films with huge casts.
nonisolated struct YearInReviewCreditEvidence {
    private let source: YearInReviewPeople
    private var covered = 0
    private var otherAppearances = 0
    private var films: [Int: [YearInReviewPosterFilm]] = [:]
    private var witnesses = YearInReviewPeopleCounter()

    init?(_ source: YearInReviewPeople, filmCount: Int) {
        let leaders = source.mostFrequent
        let ids = leaders.examples.map(\.id)
        guard source.filmCount == filmCount, source.coveredFilmCount >= 0,
              source.coveredFilmCount <= filmCount,
              ids.count == min(leaders.count, YearInReviewClubRules.exampleLimit),
              Set(ids).count == ids.count,
              leaders.examples.allSatisfy({ person in
                  person.id > 0 && person.filmCount >= YearInReviewPersonalRules.minimumPersonFilms
                      && person.filmCount <= source.coveredFilmCount
              }) else { return nil }
        self.source = source
    }

    mutating func record(_ names: [Int: String], on film: YearInReviewPosterFilm, watched: Date) {
        guard !names.isEmpty else { return }
        covered += 1
        var matched: [Int: String] = [:]
        for person in source.mostFrequent.examples {
            guard let name = names[person.id] else { continue }
            films[person.id, default: []].append(film)
            matched[person.id] = name
        }
        // The unshown part of a tie also needs enough distinct film credits.
        // This necessary bound uses dictionary counts, never other people's names.
        let hidden = source.mostFrequent.count - source.mostFrequent.examples.count
        otherAppearances += min(hidden, names.count - matched.count)
        // Reuse the exact latest-name and equal-timestamp rules on at most
        // three IDs. Cancellation is checked per film by the outer traversal.
        if !matched.isEmpty {
            witnesses.record(matched, watched: watched, filmID: film.id, checkpoint: {})
        }
    }

    func verified() -> [YearInReviewCredit]? {
        let examples = source.mostFrequent.examples
        let hidden = source.mostFrequent.count - examples.count
        guard covered == source.coveredFilmCount,
              hidden <= otherAppearances / (examples.first?.filmCount ?? 1),
              witnesses.summary(checkpoint: {}).mostFrequent.examples == examples else { return nil }
        var credits: [YearInReviewCredit] = []
        for person in examples {
            guard let rows = films[person.id], rows.count == person.filmCount else { return nil }
            credits.append(YearInReviewCredit(person: person, films: rows))
        }
        return credits
    }
}
