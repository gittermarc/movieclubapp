import Foundation
import Testing
@testable import filmfreaks

/// Real source, calculation and calendar. Scenarios only vary the input rows.
struct YearInReviewClubSceneFixture {
    private typealias Club = YearInReviewHistory
    let source: YearInReviewSource
    let index: YearInReviewIndex
    let report: YearInReviewClubReport
    let calendar: YearInReviewFilmCalendar
    let scenes: YearInReviewClubScenes

    init(
        _ films: [Movie] = YearInReviewHistory.watched, members: [User] = YearInReviewHistory.members,
        year: Int = 2026
    ) throws {
        let input = try Club.source(films, members: members)
        let data = input.index(calendar: Club.calendar)
        let result = try #require(YearInReviewClubCalculator.calculate(index: data, year: year))
        let dates = YearInReviewFilmCalendar.make(index: data, club: result, checkpoint: {})
        let selected = try #require(dates)
        let projection = YearInReviewClubScenes.make(index: data, report: result, calendar: selected,
                                                     source: input, checkpoint: {})
        source = input
        index = data
        report = result
        calendar = selected
        scenes = try #require(projection)
    }
}
