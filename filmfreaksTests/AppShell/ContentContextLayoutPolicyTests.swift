import Foundation
import Testing
@testable import filmfreaks

struct ContentContextLayoutPolicyTests {
    @Test func compactControlsFitAtTheActualWidthAndFallBackBeforeTheyOverlap() {
        #expect(arrangement(240) == .inline)
        #expect(arrangement(239) == .twoRows)
        #expect(arrangement(138) == .twoRows)
        #expect(arrangement(137) == .vertical)
        #expect(arrangement(190, activity: nil) == .inline)
        #expect(arrangement(189, activity: nil) == .twoRows)
    }

    @Test func accessibilityAndScaledMinimaReflowEvenOnTheSameWindow() {
        #expect(arrangement(540, accessibility: true) == .twoRows)
        #expect(ContentContextLayoutPolicy.arrangement(width: 320, groupMinimum: 192,
            memberMinimum: 176, activityWidth: 70, spacing: 6, usesAccessibilityText: false) == .twoRows)
        #expect(arrangement(280, activity: 70) == .inline)
    }

    @Test(arguments: [CGFloat.zero, -1, .infinity, .nan])
    func unmeasuredWidthsNeverEnableTheSingleRow(width: CGFloat) {
        #expect(arrangement(width) == .vertical)
    }

    private func arrangement(_ width: CGFloat, activity: CGFloat? = 44,
                             accessibility: Bool = false) -> ContentContextLayoutPolicy.Arrangement {
        ContentContextLayoutPolicy.arrangement(width: width, groupMinimum: 96,
            memberMinimum: 88, activityWidth: activity, spacing: 6, usesAccessibilityText: accessibility)
    }
}
