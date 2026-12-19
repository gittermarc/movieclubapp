import Foundation

nonisolated enum YearInReviewPhase: Equatable, Sendable {
    case loading
    case unavailable
    case ready(YearInReviewSnapshot)
}

/// Only the bounded evidence used on this screen receives local labels.
nonisolated struct YearInReviewSnapshot: Equatable, Sendable {
    let report: YearInReviewClubReport
    let years: [Int]
    let currentYear: Int
    let currentMonth: Int
    let currentDay: Int
    let fallbackFromYear: Int?
    let leadingMemberName: String?
    let filmTitles: [UUID: String]
    var comparison: YearInReviewComparison? = nil
}
