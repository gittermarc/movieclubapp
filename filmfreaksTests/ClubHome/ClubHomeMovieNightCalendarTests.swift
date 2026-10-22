import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ClubHomeMovieNightCalendarTests {
    private let fixture = ClubHomeTestFixture()

    @Test func lateNightUsesSixElapsedHoursAcrossMidnightAndExpiresAtTheExactLimit() throws {
        let start = fixture.date(year: 2026, month: 10, day: 18, hour: 23).addingTimeInterval(1_800)
        let end = fixture.date(year: 2026, month: 10, day: 19, hour: 5).addingTimeInterval(1_800)
        let event = fixture.event(1, start: start)
        let before = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event], now: start))
        let midnight = fixture.date(year: 2026, month: 10, day: 19)
        #expect(before.nextRefreshAt == midnight)
        let overnight = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event], now: midnight))
        let night = try #require(overnight.nextMovieNight)
        #expect(night.timing.day == .earlierDay)
        #expect(overnight.nextRefreshAt == end)
        #expect(ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event], now: end.addingTimeInterval(-0.001)))
            .nextMovieNight?.event.id == event.id)
        #expect(ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event], now: end)).nextMovieNight == nil)
    }

    @Test(arguments: [3, 10])
    func daylightSavingDaysUseActualLocalDayEndAndSixElapsedHours(month: Int) throws {
        let zone = try #require(TimeZone(identifier: "Europe/Berlin"))
        var calendar = fixture.calendar
        calendar.timeZone = zone
        let day = month == 3 ? 29 : 25
        let midnight = try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: day)))
        let end = try #require(calendar.date(byAdding: .day, value: 1, to: midnight))
        #expect(end.timeIntervalSince(midnight) == Double(month == 3 ? 23 : 25) * 3_600)
        let event = fixture.event(1, start: midnight)
        let value = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event], now: midnight, timeZone: zone))
        #expect(value.nextRefreshAt == end)
        #expect(ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event],
            now: end.addingTimeInterval(-0.001), timeZone: zone)).nextMovieNight?.event.id == event.id)
        #expect(ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event], now: end, timeZone: zone))
            .nextMovieNight == nil)

        let previousDay = try #require(calendar.date(byAdding: .day, value: -1, to: midnight))
        let lateStart = try #require(calendar.date(bySettingHour: 23, minute: 30, second: 0, of: previousDay))
        let sixHoursLater = lateStart.addingTimeInterval(6 * 3_600)
        #expect(calendar.component(.hour, from: sixHoursLater) == (month == 3 ? 6 : 4))
        let late = fixture.event(2, start: lateStart)
        let afterMidnight = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [late], now: midnight, timeZone: zone))
        #expect(afterMidnight.nextRefreshAt == sixHoursLater)
        #expect(afterMidnight.nextMovieNight?.timing.day == .earlierDay)
        #expect(ClubHomeSnapshotBuilder.build(input: fixture.input(events: [late], now: sixHoursLater, timeZone: zone))
            .nextMovieNight == nil)
    }

    @Test func changingTheInjectedTimeZoneRecomputesTheWindowAndDateRelation() throws {
        let start = fixture.date(year: 2026, month: 10, day: 18, hour: 20)
        let now = fixture.date(year: 2026, month: 10, day: 19, hour: 3)
        let event = fixture.event(1, start: start)
        let utc = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event], now: now))
        #expect(utc.nextMovieNight == nil)
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        let changed = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event], now: now, timeZone: tokyo))
        #expect(changed.nextMovieNight?.event.id == event.id)
        #expect(changed.nextMovieNight?.timing.day == .today)
        #expect(changed.nextRefreshAt == fixture.date(year: 2026, month: 10, day: 19, hour: 15))
    }

    @Test(arguments: [Calendar.Identifier.gregorian, .buddhist, .hebrew])
    func suppliedCalendarControlsDayBoundaries(identifier: Calendar.Identifier) throws {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        let start = fixture.now
        let expected = try #require(calendar.dateInterval(of: .day, for: start)?.end)
        let projection = ClubHomeMovieNightFocus.project(events: [fixture.event(1, start: start)], groupID: "club",
            now: start, calendar: calendar, timeZone: calendar.timeZone)
        #expect(projection.nextRefreshAt == expected)
        #expect(projection.event?.id == fixture.uuid(1))
    }

    @Test func headingsAndNoticeDescribeSchedulingWithoutClaimingAViewing() throws {
        let start = fixture.now
        let today = ClubHomeMovieNightTiming(start: start, now: start.addingTimeInterval(-1),
            calendar: fixture.calendar, timeZone: fixture.calendar.timeZone)
        #expect(today.heading(start: start, calendar: fixture.calendar, locale: Locale(identifier: "de_DE"),
            timeZone: fixture.calendar.timeZone) == "Heute")
        #expect(today.notice == nil)
        let upcoming = ClubHomeMovieNightTiming(start: start.addingTimeInterval(86_400), now: start,
            calendar: fixture.calendar, timeZone: fixture.calendar.timeZone)
        #expect(upcoming.heading(start: start, calendar: fixture.calendar, locale: Locale(identifier: "de_DE"),
            timeZone: fixture.calendar.timeZone) == "Nächster Filmabend")
        let late = fixture.date(year: 2026, month: 10, day: 18, hour: 23)
        let pastDay = ClubHomeMovieNightTiming(start: late, now: late.addingTimeInterval(7_200),
            calendar: fixture.calendar, timeZone: fixture.calendar.timeZone)
        let heading = pastDay.heading(start: late, calendar: fixture.calendar, locale: Locale(identifier: "de_DE"),
            timeZone: fixture.calendar.timeZone)
        #expect(heading == "Filmabend vom 18. Oktober 2026")
        #expect(pastDay.notice == "Der vorgesehene Beginn ist erreicht. Die Durchführung ist nicht bestätigt.")
    }
}
