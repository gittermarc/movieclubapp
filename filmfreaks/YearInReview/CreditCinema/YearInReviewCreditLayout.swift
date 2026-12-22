import CoreGraphics
internal import SwiftUI

@MainActor
struct YearInReviewCreditLayout {
    let size: YearInReviewStorySize

    var vertical: Bool { size.stacksControls }
    var diameter: CGFloat { max(1, min(210, size.artWidth * 0.48)) }
    var secondary: CGFloat { max(46, diameter * 0.46) }
    var cover: CGFloat { diameter / 2 }
    var headline: CGFloat { max(20, min(36, size.artWidth * 0.087)) }
}
