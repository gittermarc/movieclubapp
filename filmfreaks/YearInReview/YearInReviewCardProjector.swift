import Foundation

nonisolated enum YearInReviewCardOption: CaseIterable, Hashable, Sendable {
    case month, genre, average, title
}

/// Internal, transient choices. Opening always starts from the safe subset.
nonisolated struct YearInReviewCardEditor: Equatable, Sendable, CustomDebugStringConvertible {
    let year: Int
    let perspective: YearInReviewPerspective
    let cutoff: YearInReviewCardCutoff?
    let filmCount: Int
    private let candidates: [YearInReviewCardOption: YearInReviewCardHighlight]
    private var selected: Set<YearInReviewCardOption>

    var debugDescription: String { "YearInReviewCardEditor" }

    fileprivate init(year: Int, perspective: YearInReviewPerspective, cutoff: YearInReviewCardCutoff?,
                     filmCount: Int, candidates: [YearInReviewCardOption: YearInReviewCardHighlight]) {
        self.year = year
        self.perspective = perspective
        self.cutoff = cutoff
        self.filmCount = filmCount
        self.candidates = candidates
        selected = Set<YearInReviewCardOption>([.month, .genre]).intersection(candidates.keys)
    }

    var titleCandidate: String? {
        guard case .title(let title)? = candidates[.title] else { return nil }
        return title
    }

    var isAtLimit: Bool { selected.count >= 3 }

    func isAvailable(_ option: YearInReviewCardOption) -> Bool { candidates[option] != nil }
    func isSelected(_ option: YearInReviewCardOption) -> Bool { selected.contains(option) }

    mutating func set(_ option: YearInReviewCardOption, enabled: Bool) {
        if enabled {
            guard isAvailable(option), !isAtLimit else { return }
            selected.insert(option)
        } else {
            selected.remove(option)
        }
    }

    var selectedHighlights: [YearInReviewCardHighlight] {
        YearInReviewCardOption.allCases.compactMap { selected.contains($0) ? candidates[$0] : nil }
    }
}

/// Admission uses the reports of a single opening. Never substitute club facts
/// for unavailable personal facts. The local owner checks the selected profile.
nonisolated enum YearInReviewCardProjector {
    static func editor(
        club: YearInReviewSnapshot, personal: YearInReviewPersonalSnapshot? = nil
    ) -> YearInReviewCardEditor? {
        selection(club: club, personal: personal)?.editor
    }

    /// Keep the evidence in the opening, outside both editor and payload.
    static func selection(
        club: YearInReviewSnapshot, personal: YearInReviewPersonalSnapshot?
    ) -> (editor: YearInReviewCardEditor, winnerID: UUID?)? {
        let report = club.report
        guard report.period == .selected, report.totals.filmCount > 0,
              report.year > 0, report.year <= club.currentYear else { return nil }
        let cutoff: YearInReviewCardCutoff?
        if report.year == club.currentYear {
            guard (1..<13).contains(club.currentMonth), (1..<32).contains(club.currentDay) else { return nil }
            cutoff = YearInReviewCardCutoff(month: club.currentMonth, day: club.currentDay)
        } else {
            cutoff = nil
        }

        let facts: YearInReviewCardFacts
        if let personal {
            let mine = personal.report
            guard mine.period == .selected, mine.scope == report.scope,
                  mine.libraryRevision == report.libraryRevision, mine.year == report.year,
                  mine.range == report.range, mine.filmCount > 0,
                  mine.filmCount <= report.totals.filmCount else { return nil }
            facts = YearInReviewCardFacts(personal: personal)
        } else {
            facts = YearInReviewCardFacts(club: club)
        }
        let editor = YearInReviewCardEditor(year: report.year, perspective: facts.perspective, cutoff: cutoff,
                                            filmCount: facts.filmCount, candidates: facts.candidates)
        return (editor, facts.winnerID)
    }
}
