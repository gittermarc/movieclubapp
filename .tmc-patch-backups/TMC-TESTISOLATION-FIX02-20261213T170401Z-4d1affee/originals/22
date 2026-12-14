import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCalendarAgendaLayoutTests {
    @Test(arguments: [CGFloat(240), 260], [false, true])
    func dateControlFitsTheActualInnerWidth(width: CGFloat, large: Bool) throws {
        let resources = DataSafetyResources(component: "calendar-day-picker-width")
        defer { try? resources.dispose() }
        let settings = DisplaySettings(defaults: resources.defaults)
        let calendar = makeCalendar("de_DE")
        let day = date(22, calendar: calendar)
        let month = MovieNightCalendarMonthPresentation(monthAnchor: day, events: [], calendar: calendar)
        let control = MovieNightCalendarDayPicker(month: month, selectedDay: .constant(day))
        let size = measure(control, width: width, large: large, settings: settings, locale: calendar.locale!)
        #expect(size.width.isFinite && size.height.isFinite)
        #expect(size.width > 0 && size.width <= width + 1)
        #expect(size.height >= 44)
    }

    @Test(arguments: [CGFloat(280), 360], [false, true])
    func agendaFitsWithAllWeekdayNamesAndLongEventTitles(width: CGFloat, large: Bool) throws {
        let resources = DataSafetyResources(component: "calendar-agenda-width")
        defer { try? resources.dispose() }
        let settings = DisplaySettings(defaults: resources.defaults)
        let calendar = makeCalendar("de_DE")
        let day = date(22, calendar: calendar)
        let events = (19...25).map { number in
            let start = date(number, calendar: calendar)
            return MovieNightEvent(groupId: "local", proposedStart: start, createdAt: start, updatedAt: start,
                proposerUserId: UUID(), proposerName: "Lokales Mitglied mit einem langen Namen",
                suggestedMovie: MovieNightMovieRef(movieId: UUID(),
                    title: "Ein langer lokaler Filmabend für kleine Fenster und sehr große Schrift",
                    year: "2026", posterPath: nil, tmdbId: nil), note: nil, status: .open)
        }
        let snapshot = MovieNightCalendarSnapshotBuilder.build(events: events, monthAnchor: day,
            selectedDay: day, calendar: calendar)
        let month = MovieNightCalendarMonthPresentation(monthAnchor: day,
            events: snapshot.eventsInMonth, calendar: calendar)
        #expect(month.agendaDays(selectedDay: day).count == 7)
        let content = MovieNightCalendarAgendaView(month: month, selectedDay: .constant(day))
        let size = measure(content, width: width, large: large, settings: settings, locale: calendar.locale!)
        #expect(size.width.isFinite && size.height.isFinite)
        #expect(size.width > 0 && size.width <= width + 1)
        #expect(size.height >= 7 * 44)
    }

    @Test(arguments: ["de_DE", "en_US"])
    func resizingTheDateControlDoesNotChangeItsExistingDay(locale: String) throws {
        let resources = DataSafetyResources(component: "calendar-day-picker-selection")
        defer { try? resources.dispose() }
        let settings = DisplaySettings(defaults: resources.defaults)
        let calendar = makeCalendar(locale)
        let day = date(22, calendar: calendar)
        let month = MovieNightCalendarMonthPresentation(monthAnchor: day, events: [], calendar: calendar)
        let selected = CalendarDaySelectionProbe(day: day)
        let binding = Binding(get: { selected.day }, set: { selected.day = $0 })
        for width in [CGFloat(240), 540, 240] {
            for large in [false, true] {
                let size = measure(MovieNightCalendarDayPicker(month: month, selectedDay: binding),
                    width: width, large: large, settings: settings, locale: calendar.locale!)
                #expect(size.width.isFinite && size.height.isFinite)
                #expect(size.width > 0 && size.width <= width + 1)
                #expect(size.height >= 44)
                #expect(selected.day == day)
            }
        }
    }

    private func makeCalendar(_ locale: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: locale)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        calendar.firstWeekday = 2
        return calendar
    }

    private func date(_ day: Int, calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 10, day: day))!
    }

    private func measure<Content: View>(_ content: Content, width: CGFloat, large: Bool,
                                       settings: DisplaySettings, locale: Locale) -> CGSize {
        let host = UIHostingController(rootView: content.environmentObject(settings)
            .environment(\.locale, locale)
            .environment(\.dynamicTypeSize, large ? .accessibility5 : .large)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: true, reduceTransparency: true, increasedContrast: true)))
        return host.sizeThatFits(in: CGSize(width: width, height: 100_000))
    }
}

@MainActor
private final class CalendarDaySelectionProbe {
    var day: Date
    init(day: Date) { self.day = day }
}
