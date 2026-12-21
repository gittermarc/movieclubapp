#if DEBUG && targetEnvironment(simulator)
import Testing
@testable import filmfreaks

/// Expected controls are based on the fixture, independent of the reel's
/// computed page count. A month without another page has no page controls.
@MainActor
struct YearInReviewHostingMonth {
    let months: [Int]
    let month: Int
    let count: Int
    var index = 0

    private var pages: Int { (count + 2) / 3 }
    private var visible: Int { min(3, count - 3 * index) }

    func verify(_ reel: YearInReviewReel) throws {
        try #require(reel.month == month && reel.months == months)
        try #require(reel.monthFilmCount == count && reel.films.count == visible)
        try #require(reel.pageIndex == index && reel.pageCount == pages)
    }

    var actions: [YearInReviewLayoutPart] {
        var result: [YearInReviewLayoutPart] = []
        if months.count > 1 { result += months.map { YearInReviewLayoutPart.storyMonth($0) } }
        if index > 0 { result.append(.storyPagePrevious) }
        if index + 1 < pages { result.append(.storyPageNext) }
        return result
    }

    var texts: [YearInReviewLayoutPart] {
        var rows = (0..<visible).map { YearInReviewLayoutPart.storyFilm($0) }
        if pages > 1 { rows.append(.storyPagePosition) }
        return rows
    }
}
#endif
