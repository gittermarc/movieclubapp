import Foundation
import Testing
@testable import filmfreaks

/// Exercise the same detached calculation, name resolution and dated poster
/// selection as the current profile, without creating any application stores.
struct YearInReviewPersonalSceneFixture {
    private typealias Club = YearInReviewHistory
    let index: YearInReviewIndex
    let snapshot: YearInReviewPersonalSnapshot
    let calendar: YearInReviewFilmCalendar
    let scenes: YearInReviewPersonalScenes

    init(
        _ films: [Movie] = YearInReviewHistory.watched, members: [User] = YearInReviewHistory.members,
        member: User = YearInReviewHistory.a, year: Int = 2026
    ) async throws {
        let source = try Club.source(films, members: members)
        let data = source.index(calendar: Club.calendar)
        let job = YearInReviewPersonalJob(index: data, directory: source.directory, year: year,
                                          memberID: member.id, activationID: Club.id(8),
                                          generation: Club.id(9), work: .local)
        let projection = await job.runWithCalendar()
        let result = try #require(projection)
        index = data
        snapshot = result.snapshot
        calendar = result.filmCalendar
        scenes = result.scenes
    }
}
