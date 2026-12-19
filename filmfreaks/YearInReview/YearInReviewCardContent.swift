import Foundation

/// The complete payload for the card. Only the local projection below can build it.
nonisolated struct YearInReviewCardContent: Equatable, Sendable, CustomDebugStringConvertible {
    let year: Int
    let perspective: YearInReviewPerspective
    let cutoff: YearInReviewCardCutoff?
    let filmCount: Int
    let highlights: [YearInReviewCardHighlight]

    var debugDescription: String { "YearInReviewCardContent" }

    fileprivate init(year: Int, perspective: YearInReviewPerspective, cutoff: YearInReviewCardCutoff?,
                     filmCount: Int, highlights: [YearInReviewCardHighlight]) {
        self.year = year
        self.perspective = perspective
        self.cutoff = cutoff
        self.filmCount = filmCount
        self.highlights = highlights
    }
}

nonisolated struct YearInReviewCardCutoff: Equatable, Sendable {
    let month: Int
    let day: Int
}

nonisolated enum YearInReviewCardHighlight: Equatable, Sendable, CustomDebugStringConvertible {
    case month(number: Int, filmCount: Int)
    case genre(name: String, filmCount: Int)
    case average(value: Double, numericCount: Int, filmCount: Int)
    case title(String)

    var debugDescription: String { "YearInReviewCardHighlight" }
}

extension YearInReviewCardEditor {
    /// Never pass the editor or its unselected candidates to a consumer of card data.
    nonisolated var content: YearInReviewCardContent {
        YearInReviewCardContent(year: year, perspective: perspective, cutoff: cutoff,
                                filmCount: filmCount, highlights: selectedHighlights)
    }
}
