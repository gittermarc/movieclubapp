import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct TimelineCardLayoutTests {
    @Test func actualContainerWidthTextRequirementsAndAccessibilitySelectTheComposition() {
        #expect(mode(width: 280, informationHeight: 90) == .stacked)
        #expect(mode(width: 320, informationHeight: 90) == .overlay)
        #expect(mode(width: 320, informationHeight: 220) == .stacked)
        #expect(mode(width: 320, informationHeight: nil) == .stacked)
        #expect(mode(width: 320, informationHeight: 90, largeText: true) == .stacked)
        #expect(mode(width: 768, informationHeight: 220) == .sideBySide)
        #expect(mode(width: 1_024, informationHeight: 220) == .sideBySide)
        #expect(mode(width: 1_024, informationHeight: 220, accessibilityText: true) == .stacked)
        #expect(mode(width: 768, informationHeight: 220, scale: 2, largeText: true) == .stacked)
    }

    @Test(arguments: [280.0, 320.0, 768.0, 1_024.0])
    func actualInformationViewGrowsForCompleteLongTextAndLargestFont(width: Double) throws {
        let brief = TimelineCardInformationView(
            presentation: TimelineQualityTestSupport.presentation(TimelineQualityTestSupport.movie()),
            onPoster: false
        )
        let complete = TimelineCardInformationView(
            presentation: TimelineQualityTestSupport.presentation(TimelineQualityTestSupport.movie(longText: true)),
            onPoster: false
        )
        let short = try TimelineQualityTestSupport.measure(brief, width: width)
        let long = try TimelineQualityTestSupport.measure(complete, width: width)
        let largest = try TimelineQualityTestSupport.measure(complete, width: width, size: .accessibility5)
        #expect(short.height > 0 && long.height > short.height)
        #expect(largest.height.isFinite && largest.height > long.height)
        #expect(long.width <= width + 0.5 && largest.width <= width + 0.5)
    }

    @Test func nativeInformationHeightActuallyRejectsAnOverfilledPhoneOverlay() throws {
        let projection = TimelineQualityTestSupport.presentation(TimelineQualityTestSupport.movie(longText: true))
        let measured = try TimelineQualityTestSupport.measure(
            TimelineCardInformationView(presentation: projection, onPoster: true), width: 320
        )
        #expect(mode(width: 320, informationHeight: measured.height) == .stacked)
        #expect(projection.title == TimelineQualityTestSupport.longTitle)
        #expect(projection.locationText == TimelineQualityTestSupport.longLocation)
    }

    @Test func posterBoundsStayUsefulOnWideContainersAndAccessibilityStacks() {
        let ordinary = TimelineCardLayoutPolicy.posterSize(width: 320, mode: .overlay, aspectRatio: 2.0 / 3.0)
        let wide = TimelineCardLayoutPolicy.posterSize(width: 1_024, mode: .sideBySide, aspectRatio: 2.0 / 3.0)
        let accessible = TimelineCardLayoutPolicy.posterSize(width: 1_024, mode: .stacked, aspectRatio: 2.0 / 3.0)
        #expect(ordinary == CGSize(width: 320, height: 480))
        #expect(wide.width <= 280 && wide.height <= 420)
        #expect(accessible.width <= 360 && accessible.height <= 540)
        #expect(wide.width < ordinary.width)
    }

    @Test(arguments: [280.0, 320.0, 768.0, 1_024.0], [DynamicTypeSize.large, .accessibility5])
    func mountedCardsSettleAtTheirActualContainerAndRetainAllInformation(width: Double, size: DynamicTypeSize) async throws {
        let movie = TimelineQualityTestSupport.movie(longText: true, posterPath: "/local.png", dated: false)
        let expectedMode: TimelineCardLayoutMode = size.isAccessibilitySize || width < 600 ? .stacked : .sideBySide
        let expectedPoster = TimelineCardLayoutPolicy.posterSize(
            width: width, mode: expectedMode, aspectRatio: 2.0 / 3.0
        )
        let native = try await TimelineQualityTestSupport.settledCard(
            movie, width: width, size: size, expectedPosterSize: expectedPoster,
            expectedMode: expectedMode
        )
        #expect(native.cardSize.height.isFinite && native.cardSize.height > 0)
        #expect(native.cardSize.width <= width + 0.5)
        if expectedMode == .stacked { #expect(native.cardSize.height > expectedPoster.height) }
        #expect(!native.imageTargets.isEmpty)
        #expect(movie.watchedDate == nil)
    }

    @Test func mountedOrdinaryPhoneRetainsTheFamiliarPosterOverlayAfterNativeTextMeasurement() async throws {
        let movie = TimelineQualityTestSupport.movie(posterPath: "/local.png")
        let poster = CGSize(width: 320, height: 480)
        let native = try await TimelineQualityTestSupport.settledCard(
            movie, width: 320, size: .large, expectedPosterSize: poster, expectedMode: .overlay
        )
        #expect(abs(native.cardSize.height - poster.height) < 0.5)
        #expect(abs(native.cardSize.width - poster.width) < 0.5)
    }

    @Test(arguments: [280.0, 768.0])
    func unknownDateAndMissingPosterKeepNaturalNativeGeometry(width: Double) throws {
        let projection = TimelineQualityTestSupport.presentation(TimelineQualityTestSupport.movie(longText: true, dated: false))
        let information = TimelineCardInformationView(presentation: projection, onPoster: false)
        let readable = try TimelineQualityTestSupport.measure(information, width: width, size: .accessibility5)
        let opaque = try TimelineQualityTestSupport.measure(information, width: width, size: .accessibility5, opaque: true)
        #expect(projection.watchedDateText == "Datum unbekannt")
        #expect(readable.height > 0 && readable.height.isFinite && readable.width <= width + 0.5)
        #expect(abs(readable.height - opaque.height) < 1)

        let motion = TimelinePosterMotion(reduceMotion: true, strength: 0.12, clamp: 26)
        let missing = try TimelineQualityTestSupport.measure(
            TimelinePosterViewport(path: nil, motion: motion).frame(width: 280, height: 420), width: 280
        )
        let available = try TimelineQualityTestSupport.measure(
            TimelinePosterViewport(path: "/local.png", motion: motion).frame(width: 280, height: 420), width: 280
        )
        #expect(missing == CGSize(width: 280, height: 420))
        #expect(available == missing)
    }

    private func mode(
        width: CGFloat, informationHeight: CGFloat?, scale: CGFloat = 1,
        largeText: Bool = false, accessibilityText: Bool = false
    ) -> TimelineCardLayoutMode {
        TimelineCardLayoutPolicy.mode(
            width: width, informationHeight: informationHeight, posterAspectRatio: 2.0 / 3.0,
            textScale: scale, largeText: largeText, accessibilityText: accessibilityText,
            padding: 12, spacing: 8
        )
    }
}
