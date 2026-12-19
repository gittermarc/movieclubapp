#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@Suite(.serialized)
@MainActor
struct YearInReviewComparisonLayoutTests {
    private typealias History = YearInReviewHistory
    private typealias Compare = YearInReviewComparisonCalculator

    @Test(arguments: [CGFloat(280), 320, 768, 1_024], [false, true])
    func bothPerspectivesFitWithTiedChangesAndLongNames(width: CGFloat, dark: Bool) throws {
        for personal in [false, true] {
            let page = try page(personal: personal, long: true)
            for adapted in [false, true] {
                let normal = measure(page, width: width, text: .large, dark: dark, adapted: adapted)
                let maximum = measure(page, width: width, text: .accessibility5, dark: dark, adapted: adapted)
                #expect(normal.width > 0 && normal.width <= width + 1)
                #expect(maximum.width > 0 && maximum.width <= width + 1)
                #expect(normal.height.isFinite && normal.height > 100)
                #expect(maximum.height.isFinite && maximum.height > normal.height)
            }
        }
    }

    @Test func longTitlesAndProfileNamesCanIncreaseHeightAtNarrowWidths() throws {
        for personal in [false, true] {
            let compact = try page(personal: personal, long: false)
            let expanded = try page(personal: personal, long: true)
            let first = measure(compact, width: 280, text: .accessibility5, dark: false)
            let second = measure(expanded, width: 280, text: .accessibility5, dark: false)
            #expect(second.width <= 281)
            #expect(second.height.isFinite && second.height > first.height)
        }
    }

    private func page(personal: Bool, long: Bool) throws -> YearInReviewPageView {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let title = long ? "Die Geschichte der verschwundenen Filmvorführerin vom anderen Ende der Welt" : "Kino"
        let name = long ? "Ein besonders langer vollständiger Name des ausgewählten Mitglieds" : "A"
        let a = User(id: History.a.id, name: name)
        let b = User(id: History.b.id, name: long ? "Ein Mitglied mit einem sehr langen Doppelnamen" : "B")
        var films: [Movie] = []
        for position in 0..<8 {
            let key = UInt8(position)
            let current = position < 4
            let date = current ? History.now : History.instant("2025-03-01T12:00:00Z")
            let genre = position % 4 < (current ? 3 : 1) ? "Thriller" : "Drama"
            let rows = [History.row(80 + key, a, 9), History.row(90 + key, b, 9)]
            films.append(History.film(30 + key, title, date, rows, genre: genre))
        }
        let source = try History.source(films, members: [a, b])
        let index = source.index(calendar: History.calendar)
        let titles = index.films.mapValues { $0.title }
        let report = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2026))
        let comparison = try #require(Compare.calculate(index: index, club: report))
        #expect(comparison.genreShiftCount == 2)
        #expect(report.bestRated.count == 4)
        let snapshot = YearInReviewSnapshot(
            report: report, years: index.availableYears, currentYear: 2026, currentMonth: 9, currentDay: 30,
            fallbackFromYear: nil, leadingMemberName: nil, filmTitles: titles, comparison: comparison
        )
        var detail: YearInReviewPersonalSnapshot?
        if personal {
            let own = YearInReviewPersonalCalculator.calculate(index: index, year: 2026, memberID: a.id)
            let mine = try #require(own)
            let changes = try #require(Compare.calculate(index: index, personal: mine))
            #expect(changes.genreShiftCount == 2)
            #expect(mine.bestRated.count == 4)
            detail = YearInReviewPersonalSnapshot(report: mine, filmTitles: titles, peerNames: [b.id: b.name],
                                                  comparison: changes)
        }
        return YearInReviewPageView(phase: .ready(snapshot), onSelect: { _ in }, onRetry: {},
                                    profile: YearInReviewProfile(id: a.id, name: a.name),
                                    personal: detail, isPersonalRequested: personal, onPerspective: { _ in })
    }

    private func measure(_ page: YearInReviewPageView, width: CGFloat,
                         text: DynamicTypeSize, dark: Bool, adapted: Bool = true) -> CGSize {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "de_DE")
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let content = page
            .environmentObject(DisplaySettings.transient())
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .environment(\.dynamicTypeSize, text)
            .environment(\.colorScheme, dark ? .dark : .light)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: adapted, reduceTransparency: adapted, increasedContrast: adapted))
        return UIHostingController(rootView: content).sizeThatFits(in: CGSize(width: width, height: 100_000))
    }
}
#endif
