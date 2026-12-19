import Foundation

nonisolated enum YearInReviewClubRules {
    static let version = 1
    static let minimumVotes = 2
    static let exampleLimit = 3
    static let tolerance = 1e-9
}

nonisolated enum YearInReviewPeriod: Equatable, Sendable {
    case selected
    case previous
}

nonisolated struct YearInReviewTotals: Equatable, Sendable {
    let filmCount: Int
    let filmsWithContributions: Int
    let contributionCount: Int
    let numericCount: Int
    let activeMemberCount: Int
    let scoreSum: Double

    var average: Double? { numericCount > 0 ? scoreSum / Double(numericCount) : nil }
}

nonisolated struct YearInReviewMonth: Equatable, Sendable {
    nonisolated enum Phase: Equatable, Sendable {
        case past, current, upcoming, outsideComparison
    }

    let month: Int
    let phase: Phase
    /// An elapsed month without a film has zero counts. An excluded month has no sample.
    let totals: YearInReviewTotals?
}

/// Local evidence only. Resolve titles through the same index and names through the source.
nonisolated struct YearInReviewClubReport: Equatable, Sendable {
    let ruleVersion = YearInReviewClubRules.version
    let scope: MovieTasteScope
    let libraryRevision: UInt64
    let year: Int
    let period: YearInReviewPeriod
    let range: Range<Date>
    let undatedClubFilmCount: Int
    let memberCount: Int
    let totals: YearInReviewTotals
    /// Distinct local films with at least one individual number.
    let numericFilmCount: Int
    /// Distinct profiles with at least one numeric contribution in this period.
    let numericMemberCount: Int
    let months: [YearInReviewMonth]
    let busiestMonths: YearInReviewLeaders<YearInReviewFrequency<Int>>
    let mostContributions: YearInReviewLeaders<YearInReviewFrequency<UUID>>
    let genres: YearInReviewGenres
    let eligibleFilmCount: Int
    let comparableFilmCount: Int
    let bestRated: YearInReviewLeaders<YearInReviewFilmEvidence>
    let mostDivisive: YearInReviewLeaders<YearInReviewFilmEvidence>
}

extension YearInReviewSource {
    /// Local presentation only, after the caller has checked isCurrent.
    /// A namesake with no contributions still makes the label ambiguous.
    nonisolated func leadingMemberName(for report: YearInReviewClubReport) -> String? {
        let leaders = report.mostContributions
        guard report.scope == scope, report.libraryRevision == libraryRevision,
              leaders.count == 1, let winner = leaders.examples.first else { return nil }
        let names = memberDisplayNames
        guard let name = names[winner.id]?.trimmingCharacters(in: .whitespacesAndNewlines),
              !name.isEmpty else { return nil }
        let key = StableID.canonical(name)
        for (id, other) in names where id != winner.id && StableID.canonical(other) == key {
            return nil
        }
        return name
    }
}
