#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewPreviewHostingTests {
    @Test func bothReadyPagesGrowForAccessibilityAndKeepTheDecodedImage() async throws {
        try requireIsolation()
        let fixture = try YearInReviewCardFixture()
        let editors = try [fixture.clubEditor(), fixture.ownEditor()]
        for var editor in editors {
            editor.set(.average, enabled: true)
            let result = try await YearInReviewPreviewRenderer.local.preview(editor.content, version: .current)
            let ready = YearInReviewPreviewView(result: result, onEdit: {})
            #expect(ready.result === result)
            #expect(ready.result.image === result.image)
            #expect(ready.result.png == result.png)
            let readback = YearInReviewCardText.plainText(for: editor.content)
            #expect(ready.result.text == readback)
            for width: CGFloat in [280, 320, 768, 1024] {
                checkSizes(editor, state: .ready(result), width: width)
            }
        }
    }

    @Test func cancelRetryAndExplicitTitleCorrectionRemainInANarrowColumn() throws {
        try requireIsolation()
        var editor = try YearInReviewCardFixture().clubEditor()
        editor.set(.title, enabled: true)
        let states: [YearInReviewPreviewState] = [.idle, .rendering, .failed(.titleTooLong), .failed(.unavailable)]
        for state in states {
            checkSizes(editor, state: state, width: 280)
            checkSizes(editor, state: state, width: 540)
        }
    }

    private func checkSizes(_ editor: YearInReviewCardEditor, state: YearInReviewPreviewState, width: CGFloat) {
        let small = measure(editor, state: state, width: width, large: false)
        let large = measure(editor, state: state, width: width, large: true)
        #expect(small.width > 0 && small.width <= width + 1)
        #expect(large.width > 0 && large.width <= width + 1)
        #expect(small.height.isFinite && small.height > 100)
        #expect(large.height.isFinite && large.height > small.height)
    }

    private func measure(_ editor: YearInReviewCardEditor, state: YearInReviewPreviewState,
                         width: CGFloat, large: Bool) -> CGSize {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "de_DE")
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let controls = YearInReviewPreviewControls(state: state, generate: {}, discard: {})
        let page = YearInReviewCardEditorPage(editor: editor, preview: controls, onToggle: { _, _ in }, onClose: {})
            .appSectionReadableWidth(maximum: 760)
            .padding()
            .environmentObject(DisplaySettings.transient())
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.displayScale, large ? 3 : 2)
            .environment(\.dynamicTypeSize, large ? .accessibility5 : .large)
            .environment(\.colorScheme, large ? .dark : .light)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: large, reduceTransparency: large, increasedContrast: large))
        return UIHostingController(rootView: page).sizeThatFits(in: CGSize(width: width, height: 100_000))
    }

    private func requireIsolation() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
    }
}
#endif
