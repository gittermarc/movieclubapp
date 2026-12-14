internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

@MainActor
struct MovieMetadataHeroLayoutTests {
    private let longTitle = "Die außergewöhnlich lange Reise durch alle fünf Stadtteile von New York und ihre unvergesslichen Geschichten, Begegnungen und Geheimnisse"

    @Test func longTitleGrowsInsteadOfBeingClippedToAShortHero() {
        let short = measuredHeight(title: "Ein Film", width: 320, textSize: .large)
        let long = measuredHeight(title: longTitle, width: 320, textSize: .large)

        #expect(long > short)
        #expect(long.isFinite)
    }

    @Test func accessibilityTextGetsSpaceInNarrowAndWideWindows() {
        let standard = measuredHeight(title: longTitle, width: 320, textSize: .large)
        let accessible = measuredHeight(title: longTitle, width: 320, textSize: .accessibility3)
        let wide = measuredHeight(title: longTitle, width: 1_024, textSize: .accessibility3)

        #expect(accessible > standard)
        #expect(wide > 0)
        #expect(wide.isFinite)
        #expect(wide < accessible)
    }

    @Test(arguments: [280.0, 320.0, 768.0, 1_024.0])
    func missingImagesAndMetadataStillHaveFiniteReadableLayout(width: Double) {
        let height = measuredHeight(title: longTitle, width: width, textSize: .accessibility2, includeMetadata: false)
        #expect(height > 0)
        #expect(height.isFinite)
    }

    @Test func reducedTransparencyDoesNotChangeContentGeometry() {
        let ordinary = measuredHeight(title: longTitle, width: 320, textSize: .large)
        let opaque = measuredHeight(title: longTitle, width: 320, textSize: .large, reduceTransparency: true)
        #expect(abs(ordinary - opaque) < 1)
    }

    @Test(arguments: [320.0, 1_024.0])
    func absentOptionalMetadataLeavesTheNarrativeItsFullReadableWidth(width: Double) {
        let primaryOnly = measuredContentHeight(narrative, width: width)
        let absentSecondary = measuredContentHeight(
            MovieDetailAdaptiveColumns { narrative } trailing: { EmptyView() }, width: width
        )
        let absentPrimary = measuredContentHeight(
            MovieDetailAdaptiveColumns { EmptyView() } trailing: { narrative }, width: width
        )

        #expect(primaryOnly > 0)
        #expect(abs(primaryOnly - absentSecondary) < 1)
        #expect(abs(primaryOnly - absentPrimary) < 1)
    }

    private var narrative: some View {
        Text(longTitle + " " + longTitle)
            .font(.body)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func measuredContentHeight<Content: View>(_ content: Content, width: Double) -> CGFloat {
        let host = UIHostingController(rootView: content
            .environmentObject(DisplaySettings.transient())
            .environment(\.dynamicTypeSize, .large))
        return host.sizeThatFits(in: CGSize(width: width, height: 20_000)).height
    }

    private func measuredHeight(
        title: String,
        width: Double,
        textSize: DynamicTypeSize,
        includeMetadata: Bool = true,
        reduceTransparency: Bool = false
    ) -> CGFloat {
        let hero = MovieMetadataHeroHeaderView(
            posterURL: nil, backdropURL: nil, posterFallbackBackgroundURL: nil,
            title: title, yearText: includeMetadata ? "2026" : nil,
            tmdbRating: includeMetadata ? 7.4 : nil, groupRating: includeMetadata ? 8.2 : nil,
            runtimeText: includeMetadata ? "148 Min." : nil, certificationText: includeMetadata ? "FSK 12" : nil
        )
        .environmentObject(DisplaySettings.transient())
        .environment(\.dynamicTypeSize, textSize)
        .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
            reduceMotion: false, reduceTransparency: reduceTransparency
        ))
        let host = UIHostingController(rootView: hero)
        return host.sizeThatFits(in: CGSize(width: width, height: 20_000)).height
    }
}
