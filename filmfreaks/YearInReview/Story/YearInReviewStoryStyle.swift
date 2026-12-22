import CoreGraphics
internal import SwiftUI

/// The five bundled faces and the cinema palette stay local to the film year.
struct YearInReviewStoryStyle {
    let personal: Bool

    static let cream = Color(red: 1, green: 241 / 255, blue: 210 / 255)
    static let navy = Color(red: 16 / 255, green: 29 / 255, blue: 49 / 255)
    static let midnight = Color(red: 9 / 255, green: 20 / 255, blue: 36 / 255)
    static let mint = Color(red: 129 / 255, green: 229 / 255, blue: 214 / 255)

    var accent: Color {
        personal ? Self.mint
                 : Color(red: 1, green: 178 / 255, blue: 103 / 255)
    }

    var perspective: String { personal ? "Mein Jahr" : "Unser Jahr" }
    var other: String { personal ? "Unser Jahr" : "Mein Jahr" }

    static let label = Font.custom("DMSans-Bold", size: 16, relativeTo: .headline)
    static let copy = Font.custom("DMSans-Regular", size: 16, relativeTo: .body)
    static let mono = Font.custom("DMMono-Regular", size: 12, relativeTo: .caption)
}

/// Use the actual window, including split view. A wide accessibility layout
/// keeps the index, but places it below the stage in the same vertical scroll.
struct YearInReviewStorySize {
    let viewport: CGSize
    let textSize: DynamicTypeSize

    var hasIndex: Bool { viewport.width >= 720 }
    var sideBySide: Bool { hasIndex && !textSize.isAccessibilitySize }
    var stacksControls: Bool { width < 320 || textSize > .large }
    var inset: CGFloat { hasIndex ? 18 : 0 }
    var gutter: CGFloat { width > 400 ? 24 : 16 }
    var indexWidth: CGFloat { min(300, viewport.width * 0.33) }
    var height: CGFloat { max(0, viewport.height - 2 * inset) }
    var width: CGFloat {
        let remaining = viewport.width - 2 * inset - (sideBySide ? indexWidth + 24 : 0)
        return min(560, max(0, remaining))
    }

    var artWidth: CGFloat { max(0, width - 2 * gutter) }
}
