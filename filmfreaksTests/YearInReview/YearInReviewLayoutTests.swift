import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewLayoutTests {
    private typealias Club = YearInReviewHistory

    @Test(arguments: [CGFloat(280), 340, 540, 1_024])
    func reportGrowsWithTextAndRespectsTheOfferedWidth(width: CGFloat) throws {
        let phase = YearInReviewPhase.ready(try snapshot())
        let standard = size(phase, width: width, text: .large)
        let adapted = size(phase, width: width, text: .accessibility5, dark: true)
        #expect(standard.width > 0 && standard.width <= width + 1)
        #expect(adapted.width > 0 && adapted.width <= width + 1)
        #expect(standard.height.isFinite && standard.height > 100)
        #expect(adapted.height.isFinite && adapted.height > standard.height)
    }

    @Test func longTitlesAndNamesIncreaseTheNaturalHeightOfANarrowReport() throws {
        let short = try snapshot()
        let title = "Die lange Reise eines ganz gewöhnlichen Kinos durch die vergangenen hundert Jahre"
        let name = "Ein Mitglied mit einem sehr langen vollständigen Namen"
        let long = try snapshot(title: title, name: name)
        let first = size(.ready(short), width: 280, text: .accessibility5)
        let second = size(.ready(long), width: 280, text: .accessibility5)
        #expect(second.width <= 281)
        #expect(second.height.isFinite && second.height > first.height)
    }

    @Test func loadingUnavailableTiesAndMissingValuesFitNarrowAndWideWindows() throws {
        let text = Club.film(30, "Text", Club.now, [Club.row(31, Club.a, nil, comment: "Gesehen")])
        let phases: [YearInReviewPhase] = [
            .loading, .unavailable, .ready(try snapshot(year: 2025)),
            .ready(try snapshot(movies: [], fallback: 2025)),
            .ready(try snapshot(movies: [Club.film(32, "Alt", nil)])),
            .ready(try snapshot(movies: [Club.film(33, "Neu", Club.now)])),
            .ready(try snapshot(movies: [text])),
            .ready(try snapshot(members: []))
        ]
        for phase in phases {
            for width in [CGFloat(280), 1_024] {
                let value = size(phase, width: width, text: .accessibility5, dark: true)
                #expect(value.width > 0 && value.width <= width + 1)
                #expect(value.height.isFinite && value.height > 0)
            }
        }
    }

    @Test func cutoffBasisAndAbsencesUseSeparateGermanLabels() throws {
        let current = try snapshot()
        let past = try snapshot(year: 2025)
        let withoutC = try snapshot(members: [Club.a, Club.b])
        let empty = try snapshot(movies: [])
        let undated = try snapshot(movies: [Club.film(30, "Alt", nil)])
        let average = try #require(current.report.totals.average)
        let pastAverage = try #require(past.report.totals.average)
        let remainingAverage = try #require(withoutC.report.totals.average)
        let spread = try #require(current.report.mostDivisive.examples.first?.deviation)
        #expect(YearInReviewViewText.cutoff(current) == "Bis 30. September 2026")
        #expect(YearInReviewViewText.cutoff(past) == "Ganzes Jahr 2025")
        #expect(YearInReviewViewText.number(average) == "8,625")
        // Both UI regressions have a nonzero fourth decimal. Keep the report unrounded.
        #expect(past.report.totals.scoreSum == 47)
        #expect(past.report.totals.numericCount == 7)
        #expect(pastAverage == 47.0 / 7.0)
        #expect(withoutC.report.totals.scoreSum == 50)
        #expect(withoutC.report.totals.numericCount == 6)
        #expect(remainingAverage == 50.0 / 6.0)
        let english = Locale(identifier: "en_US")
        #expect(YearInReviewViewText.number(pastAverage) == "6,714")
        #expect(YearInReviewViewText.number(pastAverage, locale: english) == "6.714")
        #expect(YearInReviewViewText.number(remainingAverage) == "8,333")
        #expect(YearInReviewViewText.number(2.0 / 3.0) == "0,667")
        #expect(YearInReviewViewText.number(8.5) == "8,5")
        #expect(YearInReviewViewText.number(spread) == "1,633")
        #expect(YearInReviewViewText.number(9) == "9")
        #expect(YearInReviewViewText.basis(current.report.totals) == "8 Zahlen aus 10 Beiträgen")
        #expect(YearInReviewViewText.emptyYear(empty) == "Für dieses Jahr sind noch keine Filme eingetragen.")
        #expect(YearInReviewViewText.emptyYear(undated) == "Bis zum Stichtag liegen nur Filme ohne Sichtungsdatum vor.")
        #expect(YearInReviewViewText.reason(.noNumbers) == "Es gibt nur Textbeiträge ohne Zahlenwertung.")
        #expect(YearInReviewViewText.reason(.noContributions) == "Für dieses Jahr gibt es noch keine zugeordneten Beiträge.")
    }

    private func snapshot(
        year: Int = 2026, movies: [Movie] = Club.watched, members: [User] = Club.members,
        fallback: Int? = nil, title: String? = nil, name: String? = nil
    ) throws -> YearInReviewSnapshot {
        let source = try Club.source(movies, members: members)
        let index = source.index(calendar: Club.calendar)
        let report = try #require(YearInReviewClubCalculator.calculate(index: index, year: year))
        var titles = index.films.mapValues { $0.title }
        if let title { titles[Club.id(13)] = title }
        return YearInReviewSnapshot(
            report: report, years: index.availableYears, currentYear: 2026, currentMonth: 9, currentDay: 30,
            fallbackFromYear: fallback, leadingMemberName: name ?? source.leadingMemberName(for: report),
            filmTitles: titles
        )
    }

    private func size(
        _ phase: YearInReviewPhase, width: CGFloat, text: DynamicTypeSize, dark: Bool = false
    ) -> CGSize {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "de_DE")
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let content = YearInReviewPageView(phase: phase, onSelect: { _ in }, onRetry: {})
            .environmentObject(DisplaySettings.transient())
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .environment(\.dynamicTypeSize, text)
            .environment(\.colorScheme, dark ? .dark : .light)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: true, reduceTransparency: true, increasedContrast: dark))
        return UIHostingController(rootView: content).sizeThatFits(in: CGSize(width: width, height: 100_000))
    }
}
