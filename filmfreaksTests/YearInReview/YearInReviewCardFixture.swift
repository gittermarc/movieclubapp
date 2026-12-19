import Foundation
import Testing
@testable import filmfreaks

/// Real, deterministic PR01–05 reports. Only the expectations in the tests
/// describe what may leave this fixture.
struct YearInReviewCardFixture {
    private let index: YearInReviewIndex
    private let directory: YearInReviewDirectory
    let club: YearInReviewSnapshot

    init(
        _ films: [Movie] = YearInReviewHistory.watched,
        members: [User] = YearInReviewHistory.members,
        group: String = YearInReviewHistory.group, year: Int = 2026
    ) throws {
        let source = try YearInReviewHistory.source(films, members: members, groupID: group)
        let data = source.index(calendar: YearInReviewHistory.calendar)
        let report = try #require(YearInReviewClubCalculator.calculate(index: data, year: year))
        let changes = try #require(YearInReviewComparisonCalculator.calculate(index: data, club: report))
        let ids = (report.bestRated.examples + report.mostDivisive.examples).map(\.filmID)
        var titles: [UUID: String] = [:]
        for id in ids { titles[id] = data.films[id]?.title }
        index = data
        directory = source.directory
        club = YearInReviewSnapshot(
            report: report, years: data.availableYears, currentYear: 2026, currentMonth: 9, currentDay: 30,
            fallbackFromYear: nil, leadingMemberName: source.leadingMemberName(for: report),
            filmTitles: titles, comparison: changes
        )
    }

    func personal(_ user: User = YearInReviewHistory.a) throws -> YearInReviewPersonalSnapshot {
        let result = YearInReviewPersonalCalculator.calculate(index: index, year: club.report.year, memberID: user.id)
        let report = try #require(result)
        let changes = try #require(YearInReviewComparisonCalculator.calculate(index: index, personal: report))
        var titles: [UUID: String] = [:]
        for id in report.filmIDs { titles[id] = index.films[id]?.title }
        var peers: [UUID: String] = [:]
        for id in report.peerIDs { peers[id] = directory.uniqueNames[id] }
        return YearInReviewPersonalSnapshot(report: report, filmTitles: titles, peerNames: peers, comparison: changes)
    }

    func clubEditor() throws -> YearInReviewCardEditor {
        try #require(YearInReviewCardProjector.editor(club: club))
    }

    func ownEditor(_ user: User = YearInReviewHistory.a) throws -> YearInReviewCardEditor {
        let snapshot = try personal(user)
        return try #require(YearInReviewCardProjector.editor(club: club, personal: snapshot))
    }
}
