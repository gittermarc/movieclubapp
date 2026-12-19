import Foundation

nonisolated enum YearInReviewClubCalculator {
    /// Select only offered years. A valid comparison may itself have zero films.
    static func calculate(
        index: YearInReviewIndex, year: Int, period: YearInReviewPeriod = .selected
    ) -> YearInReviewClubReport? {
        calculate(index: index, year: year, period: period, checkpoint: {})
    }

    static func calculate(
        index: YearInReviewIndex, year: Int, period: YearInReviewPeriod,
        checkpoint: () throws -> Void
    ) rethrows -> YearInReviewClubReport? {
        try checkpoint()
        guard let selection = index.selection(for: year) else { return nil }
        let slice = period == .selected ? selection.selected : selection.previous
        let range = period == .selected ? selection.periods.selected : selection.periods.previous
        let calendar = index.calendar
        var window = YearInReviewWindow()

        for month in 1..<13 {
            let phase: YearInReviewMonth.Phase
            if year < calendar.currentYear || month < calendar.currentMonth {
                phase = .past
            } else if period == .previous {
                phase = month == calendar.currentMonth ? .past : .outsideComparison
            } else {
                phase = month == calendar.currentMonth ? .current : .upcoming
            }
            guard try window.append(month: month, phase: phase, slice: slice, index: index,
                                    checkpoint: checkpoint) else {
                return nil
            }
        }

        let totals = window.year.totals(active: slice.byMember.count)
        let members = slice.byMember.keys.sorted { $0.uuidString < $1.uuidString }.map {
            YearInReviewFrequency(id: $0, filmCount: slice.byMember[$0, default: []].count)
        }
        let activityReason: YearInReviewAbsence
        if totals.filmCount == 0 {
            activityReason = .noFilms
        } else if index.memberIDs.isEmpty {
            activityReason = .noMembers
        } else {
            activityReason = .noContributions
        }
        let missingScores: YearInReviewAbsence? = totals.numericCount > 0
            ? nil : (totals.contributionCount == 0 ? activityReason : .noNumbers)
        let missingSpread: YearInReviewAbsence = window.comparable == 0
            ? .insufficientIndividualScores : .noDisagreement
        return YearInReviewClubReport(
            scope: index.scope, libraryRevision: index.libraryRevision,
            year: period == .selected ? year : year - 1, period: period, range: range,
            undatedClubFilmCount: index.undatedFilmIDs.count, memberCount: index.memberIDs.count,
            totals: totals, numericFilmCount: window.numericFilms,
            numericMemberCount: window.numericMembers.count, months: window.months,
            busiestMonths: YearInReviewFrequency<Int>.leaders(in: window.monthCounts, ifEmpty: .noFilms),
            mostContributions: YearInReviewFrequency<UUID>.leaders(in: members, ifEmpty: activityReason),
            genres: window.genres.summary(),
            eligibleFilmCount: window.eligible, comparableFilmCount: window.comparable,
            bestRated: window.best.leaders(ifEmpty: missingScores ?? .insufficientRatingVotes),
            mostDivisive: window.spread.leaders(ifEmpty: missingScores ?? missingSpread)
        )
    }
}

private nonisolated struct YearInReviewWindow {
    var year = Counts()
    var months: [YearInReviewMonth] = []
    var monthCounts: [YearInReviewFrequency<Int>] = []
    var genres = YearInReviewGenreCounter()
    var numericFilms = 0
    var numericMembers = Set<UUID>()
    var eligible = 0
    var comparable = 0
    var best = YearInReviewFilmPeak()
    var spread = YearInReviewFilmPeak()

    /// The month sets partition the window. Sort only keys to fix the summation order.
    mutating func append(
        month: Int, phase: YearInReviewMonth.Phase, slice: YearInReviewSlice, index: YearInReviewIndex,
        checkpoint: () throws -> Void
    ) rethrows -> Bool {
        try checkpoint()
        guard phase != .upcoming && phase != .outsideComparison else {
            months.append(YearInReviewMonth(month: month, phase: phase, totals: nil))
            return true
        }
        var counts = Counts()
        var active: Set<UUID> = []
        let ids = slice.byMonth[month, default: []]
        for id in ids.sorted(by: { $0.uuidString < $1.uuidString }) {
            try checkpoint()
            guard let film = index.films[id] else { return false }
            let evidence = YearInReviewFilmEvidence(film) { member, hasNumber in
                active.insert(member)
                if hasNumber { numericMembers.insert(member) }
            }
            counts.add(evidence)
            year.add(evidence)
            if evidence.individualCount > 0 { numericFilms += 1 }
            genres.record(film)
            if let rating = evidence.rating, rating.isEligible {
                eligible += 1
                best.record(evidence, value: rating.value)
            }
            if let deviation = evidence.deviation {
                comparable += 1
                if deviation > YearInReviewClubRules.tolerance {
                    spread.record(evidence, value: deviation)
                }
            }
        }
        let totals = counts.totals(active: active.count)
        months.append(YearInReviewMonth(month: month, phase: phase, totals: totals))
        monthCounts.append(YearInReviewFrequency(id: month, filmCount: totals.filmCount))
        return true
    }

    nonisolated struct Counts {
        private var films = 0
        private var reviewed = 0
        private var contributions = 0
        private var numbers = 0
        private var sum = 0.0

        mutating func add(_ film: YearInReviewFilmEvidence) {
            films += 1
            if film.contributionCount > 0 { reviewed += 1 }
            contributions += film.contributionCount
            numbers += film.individualCount
            sum += film.individualSum
        }

        func totals(active: Int) -> YearInReviewTotals {
            YearInReviewTotals(filmCount: films, filmsWithContributions: reviewed,
                               contributionCount: contributions, numericCount: numbers,
                               activeMemberCount: active, scoreSum: sum)
        }
    }
}
