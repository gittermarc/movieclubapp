import Foundation
import Testing
@testable import filmfreaks

struct AppShellLayoutPolicyTests {
    @Test(arguments: [CGFloat(320), 540, 768, 820, 843])
    func narrowWindowsUseNativeCompactMovieNavigation(width: CGFloat) {
        #expect(!AppShellLayoutPolicy.supportsMovieColumns(
            availableWidth: width, collectionMinimumWidth: 300,
            detailMinimumWidth: 520, usesAccessibilityText: false
        ))
    }

    @Test(arguments: [CGFloat(844), 900, 1024, 1366])
    func wideWindowsOfferCollectionAndOneDetail(width: CGFloat) {
        #expect(AppShellLayoutPolicy.supportsMovieColumns(
            availableWidth: width, collectionMinimumWidth: 300,
            detailMinimumWidth: 520, usesAccessibilityText: false
        ))
    }

    @Test func scaledTextNeedsRealRoomAndAccessibilityTextUsesOneColumn() {
        #expect(AppShellLayoutPolicy.supportsMovieColumns(
            availableWidth: 1024, collectionMinimumWidth: 300,
            detailMinimumWidth: 520, usesAccessibilityText: false
        ))
        #expect(!AppShellLayoutPolicy.supportsMovieColumns(
            availableWidth: 1024, collectionMinimumWidth: 380,
            detailMinimumWidth: 660, usesAccessibilityText: false
        ))
        #expect(AppShellLayoutPolicy.supportsMovieColumns(
            availableWidth: 1366, collectionMinimumWidth: 380,
            detailMinimumWidth: 660, usesAccessibilityText: false
        ))
        #expect(!AppShellLayoutPolicy.supportsMovieColumns(
            availableWidth: 1366, collectionMinimumWidth: 380,
            detailMinimumWidth: 660, usesAccessibilityText: true
        ))
    }

    @Test(arguments: [CGFloat.zero, -1, .infinity, .nan])
    func invalidUnmeasuredWindowsCannotCreateTwoColumns(width: CGFloat) {
        #expect(!AppShellLayoutPolicy.supportsMovieColumns(
            availableWidth: width, collectionMinimumWidth: 300,
            detailMinimumWidth: 520, usesAccessibilityText: false
        ))
    }
}
