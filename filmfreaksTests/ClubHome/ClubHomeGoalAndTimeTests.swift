import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ClubHomeGoalAndTimeTests {
    private let fixture = ClubHomeTestFixture()

    @Test func defaultFiftyIsOnlySuggestedUntilAnExplicitGoalExists() {
        let movies = [fixture.movie(1, watched: fixture.now)]
        let suggested = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: movies))
        let explicit = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: movies, goals: [2026: 50]))

        #expect(suggested.yearlyGoal.target == 50)
        #expect(suggested.yearlyGoal.isSuggestedDefault)
        #expect(!explicit.yearlyGoal.isSuggestedDefault)
        #expect(explicit.yearlyGoal.progress == 0.02)
    }

    @Test func goalsUseWatchDateCalendarYearAndExcludeMissingDates() {
        let movies = [
            fixture.movie(1, watched: fixture.date(year: 2025, month: 12, day: 31)),
            fixture.movie(2, watched: fixture.date(year: 2026, month: 1, day: 1)),
            fixture.movie(3), fixture.movie(4, watched: fixture.date(year: 2027, month: 1, day: 1))
        ]
        let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: movies, goals: [2026: 1]))

        #expect(snapshot.yearlyGoal.watchedCount == 1)
        #expect(snapshot.yearlyGoal.progress == 1)
        #expect(snapshot.yearlyGoal.year == 2026)
    }

    @Test func midnightRebuildChangesYearAndTargetWithoutSavingAGoal() {
        let before = fixture.date(year: 2026, month: 12, day: 31, hour: 23)
        let after = fixture.date(year: 2027, month: 1, day: 1)
        let goals = [2026: 60, 2027: 70]
        let old = ClubHomeSnapshotBuilder.build(input: fixture.input(goals: goals, now: before))
        let new = ClubHomeSnapshotBuilder.build(input: fixture.input(goals: goals, now: after))

        #expect(old.nextRefreshAt == after)
        #expect(old.yearlyGoal.year == 2026)
        #expect(old.yearlyGoal.target == 60)
        #expect(new.yearlyGoal.year == 2027)
        #expect(new.yearlyGoal.target == 70)
        #expect(goals == [2026: 60, 2027: 70])
    }

    @Test func injectedTimeZoneControlsYearProgressAndNextLocalMidnight() {
        let now = fixture.date(year: 2026, month: 12, day: 31, hour: 23)
        let tokyo = TimeZone(identifier: "Asia/Tokyo")!
        let movie = fixture.movie(1, watched: now)
        let utc = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: [movie], now: now))
        let local = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: [movie], now: now, timeZone: tokyo))
        var calendar = fixture.calendar
        calendar.timeZone = tokyo

        #expect(utc.yearlyGoal.year == 2026)
        #expect(local.yearlyGoal.year == 2027)
        #expect(local.yearlyGoal.watchedCount == 1)
        #expect(local.nextRefreshAt == calendar.dateInterval(of: .day, for: now)?.end)
    }

    @Test func earlierEventBoundaryWinsOverTheDailyRefresh() {
        let event = fixture.event(1)
        let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event]))

        #expect(snapshot.nextRefreshAt == event.proposedStart.addingTimeInterval(0.001))
    }

    @Test func dailyBoundaryUsesTheLocalCalendarAcrossDaylightSavingTime() {
        let berlin = TimeZone(identifier: "Europe/Berlin")!
        var calendar = fixture.calendar
        calendar.timeZone = berlin
        let dayStart = calendar.date(from: DateComponents(year: 2026, month: 3, day: 29))!
        let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(now: dayStart, timeZone: berlin))

        #expect(snapshot.nextRefreshAt.timeIntervalSince(dayStart) == 23 * 3_600)
        #expect(calendar.component(.day, from: snapshot.nextRefreshAt) == 30)
    }

    @Test func activityPreviewCapsAtThreeWithoutTruncatingTheFeedOrChangingValues() {
        let events = (1...12).map { number in
            UnifiedGroupActivityEvent(movieEvent: GroupActivityEvent(
                kind: .movieAdded, date: fixture.now.addingTimeInterval(Double(-number)),
                actorName: "Mitglied", actorId: fixture.uuid(90), movieId: fixture.uuid(number),
                movieTitle: "Film", movieYear: "2026", posterPath: nil, ratingValue: nil
            ))
        }
        let activity = ContentActivityPreviewSnapshot(items: events, allItems: events)
        let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(activity: activity))

        #expect(snapshot.activity?.items.count == 3)
        #expect(snapshot.activity?.allItems == events)
        #expect(activity.items == events)
        #expect(activity.allItems == events)
    }
}
