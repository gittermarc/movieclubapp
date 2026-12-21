import CoreGraphics
internal import SwiftUI

/// The year has a reserved typographic box. The fan crosses only the lower
/// rim of the digits. All other information uses Dynamic Type below it.
struct YearInReviewStoryNumeralView: View {
    let value: Int
    let style: YearInReviewStoryStyle
    let width: CGFloat

    var body: some View {
        Text(verbatim: String(value))
            .font(.custom("BebasNeue-Regular", fixedSize: max(1, width * 0.465)))
            .foregroundStyle(style.accent)
            .shadow(color: YearInReviewStoryStyle.midnight, radius: 0, x: 0, y: 3)
            .fixedSize()
            .frame(width: width, height: width * 0.36)
            .offset(y: width * 0.023)
            .background {
                HStack {
                    Image(systemName: "sparkle")
                        .font(.system(size: width * 0.045))
                        .offset(y: -width * 0.09)
                    Spacer()
                    Image(systemName: "sparkle")
                        .font(.system(size: width * 0.06))
                        .offset(y: width * 0.07)
                }
                .accessibilityHidden(true)
            }
    }
}
