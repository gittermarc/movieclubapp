import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ClubHomeLayoutPolicyTests {
    @Test func theActualContentWidthIncludesBothScaledMinimumsAndTheGap() throws {
        #expect(columns(719.99) == nil)
        let boundary = try #require(columns(720))
        #expect(boundary.leading == 380)
        #expect(boundary.trailing == 320)
        let wide = try #require(columns(1_040))
        #expect(wide.leading > wide.trailing)
        #expect(abs(wide.leading + wide.trailing + 20 - 1_040) < 0.001)
        #expect(wide.leading >= 380 && wide.trailing >= 320)
    }

    @Test func theSupportingPairCanUseColumnsWhileTheTopPairStillNeedsOneColumn() {
        #expect(columns(700) == nil)
        #expect(ClubHomeLayoutPolicy.columns(availableWidth: 700,
            leadingMinimumWidth: 360, trailingMinimumWidth: 280,
            spacing: 20, usesAccessibilityText: false) != nil)
    }

    @Test func scaledTextAndEveryDensityDetermineTheirOwnBoundary() {
        for gap in [CGFloat(16), 20, 24] {
            let minimum = CGFloat(380 + 320) + gap
            #expect(ClubHomeLayoutPolicy.columns(availableWidth: minimum - 0.5,
                leadingMinimumWidth: 380, trailingMinimumWidth: 320,
                spacing: gap, usesAccessibilityText: false) == nil)
            #expect(ClubHomeLayoutPolicy.columns(availableWidth: minimum,
                leadingMinimumWidth: 380, trailingMinimumWidth: 320,
                spacing: gap, usesAccessibilityText: false) != nil)
        }
        #expect(ClubHomeLayoutPolicy.columns(availableWidth: 1_040,
            leadingMinimumWidth: 570, trailingMinimumWidth: 480,
            spacing: 20, usesAccessibilityText: false) == nil)
    }

    @Test(arguments: [CGFloat(720), 1_040, 1_600])
    func accessibilityAlwaysUsesOneColumn(width: CGFloat) {
        #expect(ClubHomeLayoutPolicy.columns(availableWidth: width,
            leadingMinimumWidth: 380, trailingMinimumWidth: 320,
            spacing: 20, usesAccessibilityText: true) == nil)
    }

    @Test(arguments: [CGFloat.zero, -1, CGFloat.infinity, CGFloat.nan])
    func invalidGeometryNeverCreatesColumns(value: CGFloat) {
        #expect(columns(value) == nil)
        #expect(ClubHomeLayoutPolicy.columns(availableWidth: 1_040,
            leadingMinimumWidth: value, trailingMinimumWidth: 320,
            spacing: 20, usesAccessibilityText: false) == nil)
        #expect(ClubHomeLayoutPolicy.columns(availableWidth: 1_040,
            leadingMinimumWidth: 380, trailingMinimumWidth: value,
            spacing: 20, usesAccessibilityText: false) == nil)
        if value != 0 {
            #expect(ClubHomeLayoutPolicy.columns(availableWidth: 1_040,
                leadingMinimumWidth: 380, trailingMinimumWidth: 320,
                spacing: value, usesAccessibilityText: false) == nil)
        }
    }

    private func columns(_ width: CGFloat) -> ClubHomeLayoutPolicy.Columns? {
        ClubHomeLayoutPolicy.columns(availableWidth: width,
            leadingMinimumWidth: 380, trailingMinimumWidth: 320,
            spacing: 20, usesAccessibilityText: false)
    }
}
