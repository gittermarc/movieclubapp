import CoreGraphics
internal import SwiftUI

/// Display figures use the available stage rather than a fixed phone size.
/// The corresponding metric, heading and date follow Dynamic Type.
struct YearInReviewStoryNumeralView: View {
    let value: Int
    let style: YearInReviewStoryStyle
    let size: YearInReviewStorySize
    let onFilm: Bool
    @MovieDetailAccessibility private var accessibility

    private var fontSize: CGFloat {
        let digits = CGFloat(String(value).count)
        let widthLimit = size.artWidth / max(1.95, digits * 0.48)
        let heightLimit = max(size.artWidth * 0.34, (size.height - 408) / 1.2)
        return max(1, min(260, widthLimit, heightLimit))
    }

    var body: some View {
        Text(verbatim: String(value))
            .font(.custom("BebasNeue-Regular", fixedSize: fontSize))
            .foregroundStyle(style.accent)
            .shadow(color: YearInReviewStoryStyle.midnight, radius: 0, x: 0, y: 3)
            .frame(maxWidth: .infinity)
            .padding(.vertical, onFilm ? 8 : 0)
            .background {
                if onFilm {
                    film
                } else {
                    glints
                }
            }
    }

    private var film: some View {
        VStack(spacing: 0) {
            perforations
            Spacer(minLength: 0)
            perforations
        }
        .padding(.vertical, 7)
        .background(YearInReviewStoryStyle.midnight)
        .overlay {
            if accessibility.increasedContrast {
                Rectangle().strokeBorder(YearInReviewStoryStyle.cream, lineWidth: 2)
            }
        }
        .accessibilityHidden(true)
    }

    private var perforations: some View {
        HStack(spacing: 6) {
            ForEach(0..<16, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 1)
                    .fill(YearInReviewStoryStyle.cream)
                    .frame(height: 6)
            }
        }
        .padding(.horizontal, 8)
    }

    private var glints: some View {
        HStack {
            Image(systemName: "sparkle")
                .font(.system(size: 16))
                .offset(y: -fontSize * 0.21)
            Spacer()
            Image(systemName: "sparkle")
                .font(.system(size: 22))
                .offset(y: fontSize * 0.24)
        }
        .accessibilityHidden(true)
    }
}
