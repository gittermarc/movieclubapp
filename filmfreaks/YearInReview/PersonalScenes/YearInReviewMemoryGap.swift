import Foundation

/// A report gap alone does not say whether this was ever an editable verdict.
nonisolated struct YearInReviewMemoryGap: Equatable, Sendable {
    let film: YearInReviewPosterFilm
    let gap: YearInReviewPersonalGap
    let source: MovieTasteScoreSource

    var verdict: Int? {
        guard source == .fazit, let value = Int(exactly: gap.value), value >= 1, value <= 10,
              film.title != "Film ohne Titel",
              film.title.rangeOfCharacter(from: .alphanumerics) != nil else { return nil }
        return value
    }

    func choices(solutionIndex: Int) -> [Int] {
        guard let verdict, solutionIndex >= 0, solutionIndex < 3 else { return [] }

        // Vary the interval so its middle value is not always the answer.
        // Only the local film and the permitted input scale inform the distractors.
        let key = film.id.uuid
        let shift = [1, 0, 2][Int(key.15) % 3]
        let start = min(8, max(1, verdict - shift))
        var choices = [start, start + 1, start + 2].filter { $0 != verdict }
        if !key.14.isMultiple(of: 2) { choices.reverse() }
        choices.insert(verdict, at: solutionIndex)
        return choices
    }
}
