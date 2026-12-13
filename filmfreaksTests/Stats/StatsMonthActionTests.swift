import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct StatsMonthActionTests {
    private let locale = Locale(identifier: "de_DE")

    @Test(arguments: [280.0, 320.0, 768.0, 1_024.0])
    func monthButtonAndWrappedActionsGrowWithoutExceedingTheOfferedWidth(width: Double) throws {
        let entries = try monthEntries()
        let button = StatsMonthButton(entry: entries[0]) {}
        let actions = StatsMonthActions(entries: entries) { _ in }
        let regular = try RatingQualityLayoutSupport.measure(button, width: width)
        let largest = try RatingQualityLayoutSupport.measure(button, width: width, size: .accessibility5, opaque: true)
        let strip = try RatingQualityLayoutSupport.measure(actions, width: width)
        let expanded = try RatingQualityLayoutSupport.measure(actions, width: width, size: .accessibility5, opaque: true)
        let label = StatsMonthLabel(entry: entries[0], locale: locale)
        let unabridged = VStack(alignment: .leading, spacing: 0) {
            Text(label.title).font(.caption.weight(.semibold))
            Text(label.countText).font(.caption.monospacedDigit())
        }
        .fixedSize(horizontal: false, vertical: true)
        let reference = try RatingQualityLayoutSupport.measure(unabridged, width: width, size: .accessibility5)

        for size in [regular, largest, strip, expanded] {
            #expect(size.width >= 44 && size.width <= width + 1)
            #expect(size.height >= 44 && size.height.isFinite)
        }
        #expect(largest.height > regular.height)
        #expect(largest.height >= reference.height - 1)
        #expect(expanded.height > strip.height)
        #expect(expanded.height >= largest.height - 1)
        if width <= 320 {
            #expect(strip.height >= 2 * 44)
            #expect(expanded.height >= 2 * 44)
        }
    }

    @Test func theActionListUsesAvailableColumnsInsteadOfOneFixedHeight() throws {
        let actions = StatsMonthActions(entries: try monthEntries()) { _ in }
        let compact = try RatingQualityLayoutSupport.measure(actions, width: 280)
        let wide = try RatingQualityLayoutSupport.measure(actions, width: 1_024)
        #expect(compact.height > wide.height)
    }

    @Test func voiceOverCountUsesTheFilteredSnapshotIncludingUnratedMovies() throws {
        let context = StatsIncrementalTestSupport.context()
        var inputs = StatsIncrementalTestSupport.inputs(context: context)
        let watched = try #require(inputs.movies.first?.watchedDate)
        inputs.movies.append(Movie(title: "Ohne Beitrag", year: "2026", watchedDate: watched, watchedLocation: "Kino"))
        inputs.movies.append(Movie(title: "Nur Text", year: "2026",
            ratings: [StatsRatingRegressionFixtures.rating(user: 0, comment: "Gern wieder.")],
            watchedDate: watched, watchedLocation: "Kino"))
        inputs.movies.append(Movie(title: "Unbekanntes Datum", year: "2026", watchedDate: nil, watchedLocation: "Zuhause"))
        let snapshot = StatsIncrementalTestSupport.build(inputs)
        inputs.selectedLocationFilter = "Zuhause"
        let atHome = StatsIncrementalTestSupport.build(inputs)
        let allEntry = try #require(snapshot.moviesPerMonth.first)
        let homeEntry = try #require(atHome.moviesPerMonth.first)
        #expect(snapshot.moviesPerMonth.count == 1 && atHome.moviesPerMonth.count == 1)
        #expect(allEntry.date == homeEntry.date)
        #expect(allEntry.count == 4 && homeEntry.count == 1)
        let all = StatsMonthLabel(entry: allEntry, locale: locale)
        let home = StatsMonthLabel(entry: homeEntry, locale: locale)
        #expect(all.title == home.title)
        #expect(all.countText == "4 Filme" && home.countText == "1 Film")
        #expect(all.accessibilityLabel == "\(all.title), 4 Filme")
        #expect(home.accessibilityLabel == "\(home.title), 1 Film")
    }

    @Test func monthTitleKeepsItsYearAtLocalMidnightEastOfUTC() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 3_600))
        let start = try #require(calendar.date(from: DateComponents(year: 2026, month: 1, day: 1)))
        let label = StatsMonthLabel(entry: (start, 1), locale: locale, calendar: calendar)
        #expect(label.title == "Januar 2026")
        #expect(label.accessibilityLabel == "Januar 2026, 1 Film")
    }

    private func monthEntries() throws -> [(date: Date, count: Int)] {
        let calendar = Calendar(identifier: .gregorian)
        return try [9, 8, 7, 6].map { month in
            let date = try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: 15)))
            return (date, 987_654)
        }
    }
}
