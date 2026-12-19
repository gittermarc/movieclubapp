import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewProfileLayoutTests {
    private typealias Club = YearInReviewHistory
    private typealias Texts = YearInReviewPersonalText

    @Test(arguments: [CGFloat(280), 340, 540, 1_024])
    func thePersonalPageAndPerspectiveSwitchWrapAtAccessibilitySizes(width: CGFloat) throws {
        let content = try page()
        let regular = measure(content, width: width, text: .large)
        let accessible = measure(content, width: width, text: .accessibility5)
        #expect(regular.width > 0 && regular.width <= width + 1)
        #expect(regular.height.isFinite && regular.height > 100)
        #expect(accessible.width > 0 && accessible.width <= width + 1)
        #expect(accessible.height.isFinite && accessible.height > regular.height)
    }

    @Test func aLongSelectedNameCanIncreaseTheHeightWithoutWideningThePage() throws {
        let short = try page()
        let long = try page(name: "Ein sehr langer Profilname mit mehreren vollständig lesbaren Vornamen")
        let first = measure(short, width: 280, text: .accessibility5)
        let second = measure(long, width: 280, text: .accessibility5)
        #expect(second.width > 0 && second.width <= 281)
        #expect(second.height.isFinite && second.height > first.height)
    }

    @Test func noSelectionNoContributionTextOnlyAndSingleRatingAllFitTheNarrowPage() throws {
        let text = Club.film(31, "Text", Club.now, [Club.row(32, Club.a, nil, comment: "Gesehen")])
        let single = Club.film(33, "Allein", Club.now, [Club.row(34, Club.a, 9)])
        let pages = [
            try page(name: nil),
            try page(movies: [Club.film(30, "Ohne Beitrag", Club.now)]),
            try page(movies: [text]),
            try page(movies: [single])
        ]
        for content in pages {
            let size = measure(content, width: 280, text: .accessibility5)
            #expect(size.width > 0 && size.width <= 281)
            #expect(size.height.isFinite && size.height > 100)
        }
    }

    @Test func labelsExplainSingleValuesAndSeparateOtherRatingsFromSharedFilms() throws {
        let source = try Club.source()
        let index = source.index(calendar: Club.calendar)
        let result = YearInReviewPersonalCalculator.calculate(index: index, year: 2026, memberID: Club.a.id)
        let report = try #require(result)
        let average = try #require(report.average)
        let gap = try #require(report.largestGap.examples.first)
        let peer = try #require(report.mostSimilar.examples.first)
        #expect(Texts.numeric(report.numericCount) == "3 Bewertungen mit Note")
        #expect(Texts.score(average) == "7,667 von 10")
        #expect(Texts.gap(gap) == "3 Punkte niedriger")
        #expect(Texts.basis(gap) == "Du hast mit 6 bewertet. Der Schnitt aus 2 anderen Bewertungen liegt bei 9.")
        #expect(Texts.peer(peer) == "3 gemeinsame Filme · 1,333 Punkte Abstand")
        let other = YearInReviewPersonalGap(filmID: Club.id(40), value: 9, otherAverage: 8, otherCount: 1)
        #expect(Texts.gap(other) == "1 Punkt höher")
        #expect(Texts.basis(other) == "Du hast mit 9 bewertet. Es gibt eine andere Bewertung mit 8.")
        #expect(Texts.numeric(1) == "1 Bewertung mit Note")
        #expect(Texts.averageTitle(1) == "Deine Note · Einzelwert")
    }

    private func page(movies: [Movie] = Club.watched, name: String? = "A") throws -> YearInReviewPageView {
        let source = try Club.source(movies)
        let index = source.index(calendar: Club.calendar)
        let result = YearInReviewClubCalculator.calculate(index: index, year: 2026)
        let report = try #require(result)
        let titles = index.films.mapValues { $0.title }
        let club = YearInReviewSnapshot(
            report: report, years: index.availableYears, currentYear: 2026, currentMonth: 9, currentDay: 30,
            fallbackFromYear: nil, leadingMemberName: source.leadingMemberName(for: report), filmTitles: titles
        )
        let profile = name.map { YearInReviewProfile(id: Club.a.id, name: $0) }
        var personal: YearInReviewPersonalSnapshot?
        if let profile {
            let mine = YearInReviewPersonalCalculator.calculate(index: index, year: 2026, memberID: profile.id)
            let facts = try #require(mine)
            personal = YearInReviewPersonalSnapshot(report: facts, filmTitles: titles, peerNames: [Club.b.id: "B"])
        }
        return YearInReviewPageView(phase: .ready(club), onSelect: { _ in }, onRetry: {},
                                    profile: profile, personal: personal, onPerspective: { _ in })
    }

    private func measure(_ page: YearInReviewPageView, width: CGFloat, text: DynamicTypeSize) -> CGSize {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "de_DE")
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let content = page
            .environmentObject(DisplaySettings.transient())
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .environment(\.dynamicTypeSize, text)
            .environment(\.colorScheme, .dark)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: true, reduceTransparency: true, increasedContrast: true))
        return UIHostingController(rootView: content).sizeThatFits(in: CGSize(width: width, height: 100_000))
    }
}
