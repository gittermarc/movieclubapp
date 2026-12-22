import CoreGraphics
import Foundation
internal import SwiftUI

/// The stage supplies the column width. Only the lettering scales, including
/// the accent mark. A month change never moves the film strip to a new column.
struct YearInReviewCalendarTitle: View {
    let month: Int
    let width: CGFloat
    let accent: Color

    private var heading: AttributedString {
        var name = AttributedString(YearInReviewViewText.month(month).uppercased())
        var dot = AttributedString(".")
        dot.foregroundColor = accent
        name.append(dot)
        return name
    }

    var body: some View {
        // Keep the previous short-month size and the same baseline area for
        // every month. SwiftUI fits the complete run using the actual font.
        let pointSize = max(1, min(118, width / 3.45))
        Text(heading)
            .font(.custom("BebasNeue-Regular", fixedSize: pointSize))
            .lineLimit(1)
            .allowsTightening(false)
            .minimumScaleFactor(0.35)
            .fixedSize(horizontal: false, vertical: true)
            .yearInReviewFootprint(.storyMonthName)
            .frame(width: width * 0.92, height: pointSize * 1.03)
            .offset(y: pointSize * 0.03)
            .frame(width: width)
    }
}
