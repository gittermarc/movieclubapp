import CoreGraphics
internal import SwiftUI

/// The original 2:1 asset has its blank screen above the skyline. The
/// decorative repeat of the year is not a preview of the shareable card.
struct YearInReviewStoryCinemaView: View {
    let year: Int

    var body: some View {
        Image("FilmjahrKinosaal")
            .resizable()
            .scaledToFit()
            .overlay {
                GeometryReader { proxy in
                    Text(verbatim: String(year))
                        .font(.custom("BebasNeue-Regular", fixedSize: max(1, proxy.size.width * 0.24)))
                        .foregroundStyle(YearInReviewStoryStyle.midnight)
                        .position(x: proxy.size.width * 0.5, y: proxy.size.height * 0.34)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
