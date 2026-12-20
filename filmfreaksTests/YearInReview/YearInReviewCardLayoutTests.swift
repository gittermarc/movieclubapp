#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@Suite(.serialized)
@MainActor
struct YearInReviewCardLayoutTests {
    private typealias History = YearInReviewHistory
    private typealias Fixture = YearInReviewCardFixture

    @Test(arguments: [CGFloat(280), 320, 768, 1_024], [false, true])
    func editorAndFullReadbackFitBothPerspectives(width: CGFloat, dark: Bool) throws {
        try requireIsolation()
        let fixture = try Fixture()
        let editors = try [fixture.clubEditor(), fixture.ownEditor()]
        for var editor in editors {
            editor.set(.title, enabled: true)
            #expect(editor.isAtLimit)
            for adapted in [false, true] {
                let normal = measure(editor, width: width, text: .large, dark: dark, adapted: adapted)
                let maximum = measure(editor, width: width, text: .accessibility5, dark: dark, adapted: adapted)
                #expect(normal.width > 0 && normal.width <= width + 1)
                #expect(maximum.width > 0 && maximum.width <= width + 1)
                #expect(normal.height.isFinite && normal.height > 100)
                #expect(maximum.height.isFinite && maximum.height > normal.height)
            }
        }
    }

    @Test func longMultilingualTitleGrowsInBothTheLocalChoiceAndTheApprovedText() throws {
        try requireIsolation()
        let title = String(repeating: "遠い街の映画館 🎞️ Die Reise durch Montréal und القاهرة · ", count: 6) + "Ende"
        var films = History.watched
        let index = films.firstIndex { $0.id == History.id(13) }
        let winner = try #require(index)
        films[winner].title = title
        var short = try Fixture().clubEditor()
        var long = try Fixture(films).clubEditor()
        #expect(long.titleCandidate == title)
        #expect(YearInReviewCardText.plainText(for: long.content) == YearInReviewCardText.plainText(for: short.content))

        for enabled in [false, true] {
            short.set(.title, enabled: enabled)
            long.set(.title, enabled: enabled)
            let first = measure(short, width: 280, text: .accessibility5)
            let second = measure(long, width: 280, text: .accessibility5)
            #expect(second.width > 0 && second.width <= 281)
            #expect(second.height.isFinite && second.height > first.height)
        }
        let text = YearInReviewCardText.plainText(for: long.content)
        #expect(text.contains(title))
    }

    @Test func cardWithoutEligibleHighlightsStillFitsTheNarrowestWindow() throws {
        try requireIsolation()
        let left = History.film(30, "Winter", History.instant("2026-02-01T10:00:00Z"),
                                [History.row(80, History.a, nil, comment: "Text")])
        let right = History.film(31, "Sommer", History.instant("2026-08-01T10:00:00Z"),
                                 [History.row(81, History.a, nil, comment: "Text")])
        let fixture = try Fixture([left, right])
        let editors = try [fixture.clubEditor(), fixture.ownEditor()]
        for editor in editors {
            for option in YearInReviewCardOption.allCases {
                #expect(!editor.isAvailable(option))
            }
            let size = measure(editor, width: 280, text: .accessibility5)
            #expect(size.width > 0 && size.width <= 281)
            #expect(size.height.isFinite && size.height > 100)
        }
    }

    private func requireIsolation() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
    }

    private func measure(
        _ editor: YearInReviewCardEditor, width: CGFloat, text: DynamicTypeSize,
        dark: Bool = true, adapted: Bool = true
    ) -> CGSize {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "de_DE")
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let controls = YearInReviewPreviewControls(state: .idle, generate: {}, discard: {})
        let content = YearInReviewCardEditorPage(editor: editor, preview: controls, onToggle: { _, _ in }, onClose: {})
            .appSectionReadableWidth(maximum: 760)
            .padding()
            .environmentObject(DisplaySettings.transient())
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .environment(\.displayScale, 2)
            .environment(\.dynamicTypeSize, text)
            .environment(\.colorScheme, dark ? .dark : .light)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: adapted, reduceTransparency: adapted, increasedContrast: adapted))
        return UIHostingController(rootView: content).sizeThatFits(in: CGSize(width: width, height: 100_000))
    }
}
#endif
