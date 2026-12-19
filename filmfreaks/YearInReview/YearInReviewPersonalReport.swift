import Foundation

nonisolated enum YearInReviewPersonalRules {
    static let version = 1
    static let minimumSharedFilms = 3
    static let maximumAverageDifference = 1.4
    static let minimumPersonFilms = 2
}

/// Count all tied results. Never use presentation order to select one winner.
nonisolated struct YearInReviewPersonalLeaders<Example: Equatable & Sendable>: Equatable, Sendable {
    let count: Int
    let examples: [Example]

    init(count: Int, examples: [Example]) {
        self.count = count
        self.examples = Array(examples.prefix(YearInReviewClubRules.exampleLimit))
    }
}

nonisolated struct YearInReviewPersonalScore: Equatable, Sendable {
    let filmID: UUID
    let value: Double
    let source: MovieTasteScoreSource
}

nonisolated struct YearInReviewPersonalGap: Equatable, Sendable {
    let filmID: UUID
    let value: Double
    let otherAverage: Double
    let otherCount: Int
    var difference: Double { value - otherAverage }
}

nonisolated struct YearInReviewPersonalPeer: Equatable, Sendable {
    let memberID: UUID
    let sharedFilmCount: Int
    let averageDifference: Double
}

nonisolated struct YearInReviewPerson: Equatable, Sendable {
    let id: Int
    let name: String
    let filmCount: Int
}

nonisolated struct YearInReviewPeople: Equatable, Sendable {
    let filmCount: Int
    let coveredFilmCount: Int
    let mostFrequent: YearInReviewPersonalLeaders<YearInReviewPerson>
}

/// All denominators refer to films with an attributed contribution by memberID.
/// Member names are resolved separately by the current local presentation.
nonisolated struct YearInReviewPersonalReport: Equatable, Sendable {
    let ruleVersion = YearInReviewPersonalRules.version
    let scope: MovieTasteScope
    let libraryRevision: UInt64
    let memberID: UUID
    let year: Int
    let period: YearInReviewPeriod
    let range: Range<Date>
    let filmCount: Int
    let numericCount: Int
    let scoreSum: Double
    var average: Double? { numericCount > 0 ? scoreSum / Double(numericCount) : nil }
    let busiestMonths: YearInReviewLeaders<YearInReviewFrequency<Int>>
    let bestRated: YearInReviewPersonalLeaders<YearInReviewPersonalScore>
    /// With at least one other number. No positive gap despite comparisons means agreement.
    let comparableFilmCount: Int
    let largestGap: YearInReviewPersonalLeaders<YearInReviewPersonalGap>
    /// Peers meeting the minimum sample, before applying the distance threshold.
    let eligiblePeerCount: Int
    let mostSimilar: YearInReviewPersonalLeaders<YearInReviewPersonalPeer>
    let genres: YearInReviewGenres
    let directors: YearInReviewPeople
    let cast: YearInReviewPeople

    var filmIDs: Set<UUID> {
        Set(bestRated.examples.map(\.filmID) + largestGap.examples.map(\.filmID))
    }

    var peerIDs: Set<UUID> { Set(mostSimilar.examples.map(\.memberID)) }
}
