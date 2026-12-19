#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewFixtureParityTests {
    private typealias Club = YearInReviewHistory
    private typealias Shell = AppShellUITestYearInReview

    @Test func isolatedUIHistoryMatchesTheHandCountedMoviesRatingsAndClock() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.requiresIsolation)
        try #require(!runtime.allowsLiveServices)
        #expect(!AppShellUITestConfiguration.usesYearInReview)
        let clock = Shell()
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let moment = clock.clock.read()
        #expect(moment.calendar == Club.calendar)
        #expect(clock.now == Club.now)
        #expect(clock.calendar.identifier == .gregorian)
        #expect(clock.calendar.timeZone == utc)
        #expect(clock.calendar.locale?.identifier == "de_DE")
        #expect(Shell.members.map(\.id) == Club.members.map(\.id))
        #expect(Shell.members.map(\.name) == Club.members.map(\.name))
        let films = Shell.movies(groupID: Club.group, holdPeople: false)
        #expect(films.map(\.id) == Club.watched.map(\.id))
        for (film, reference) in zip(films, Club.watched) {
            #expect(film.groupId == reference.groupId)
            #expect(film.title == reference.title)
            #expect(film.year == reference.year)
            #expect(film.watchedDate == reference.watchedDate)
            #expect(film.genres == reference.genres)
            #expect(film.genreIds == reference.genreIds)
            #expect(film.ratings == reference.ratings)
            #expect(film.cast == reference.cast)
            #expect(film.directors == reference.directors)
        }
        let held = Shell.movies(groupID: Club.group, holdPeople: true)
        let people = held.flatMap { $0.cast ?? [] }.map(\.personId)
        #expect(people == [920_001])
        let first = try Club.source(held).index(calendar: Club.calendar)
        let second = try Club.source().index(calendar: Club.calendar)
        let actual = try #require(YearInReviewClubCalculator.calculate(index: first, year: 2026))
        let expected = try #require(YearInReviewClubCalculator.calculate(index: second, year: 2026))
        #expect(actual == expected)
    }
}
#endif
