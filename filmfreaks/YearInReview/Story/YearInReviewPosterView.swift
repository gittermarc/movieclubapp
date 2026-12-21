import CoreGraphics
internal import SwiftUI

/// The parent narrates the full title and date. The graphic itself never
/// adds an image filename, a cache path or a second VoiceOver element.
struct YearInReviewPosterView: View {
    let film: YearInReviewPosterFilm
    let image: Image?
    let width: CGFloat
    let position: Int
    var spine: CGFloat = 0
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        let corner = RoundedRectangle(cornerRadius: width * 0.038, style: .continuous)
        ZStack {
            if let image {
                image.resizable().interpolation(.high).scaledToFill()
            } else {
                YearInReviewTitleCard(film: film, width: width, position: position, spine: spine)
            }
        }
        .frame(width: width, height: width * 1.5)
        .clipShape(corner)
        .overlay {
            corner.strokeBorder(YearInReviewStoryStyle.cream.opacity(accessibility.increasedContrast ? 1 : 0.55),
                                lineWidth: accessibility.increasedContrast ? 2 : 0.65)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

private struct YearInReviewTitleCard: View {
    let film: YearInReviewPosterFilm
    let width: CGFloat
    let position: Int
    let spine: CGFloat

    private var tone: Color {
        switch position {
        case 0: Color(red: 0.05, green: 0.40, blue: 0.46)
        case 1: Color(red: 0.59, green: 0.14, blue: 0.14)
        case 2: Color(red: 0.13, green: 0.29, blue: 0.57)
        case 3: Color(red: 0.51, green: 0.12, blue: 0.34)
        default: Color(red: 0.48, green: 0.28, blue: 0.09)
        }
    }

    private var title: String {
        // The unabridged title is always in the calendar and narration.
        // Use the known day as a neutral motif for very long titles.
        if film.title.isEmpty || film.title.utf8.count > 28 {
            return "\(film.day). " + YearInReviewViewText.month(film.month)
        }
        return film.title
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [tone, YearInReviewStoryStyle.midnight],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle()
                .strokeBorder(YearInReviewStoryStyle.cream.opacity(0.38), lineWidth: width * 0.025)
                .frame(width: width * 0.82, height: width * 0.82)
                .offset(x: -spine * width * 0.28, y: -width * 0.36)
            Image(systemName: "sparkle")
                .font(.system(size: width * 0.18))
                .offset(y: -width * 0.33)
            if spine == 0 {
                lettering
                    .frame(width: width * 0.85)
                    .offset(y: width * 0.26)
            } else {
                // Outer fallback titles run down the visible edge of a fan.
                lettering
                    .frame(width: width * 1.3)
                    .rotationEffect(.degrees(spine < 0 ? -90 : 90))
                    .offset(x: spine * width * 0.31)
            }
        }
        .foregroundStyle(YearInReviewStoryStyle.cream)
        .frame(width: width, height: width * 1.5)
    }

    private var lettering: some View {
        Text(verbatim: title)
            .font(.custom("DMSans-Bold", fixedSize: width * (title.count > 9 ? 0.105 : 0.15)))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }
}
