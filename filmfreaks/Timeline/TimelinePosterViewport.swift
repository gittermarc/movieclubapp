internal import SwiftUI

nonisolated struct TimelinePosterMotion {
    let reduceMotion: Bool
    let strength: CGFloat
    let clamp: CGFloat

    var usesScrollGeometry: Bool { !reduceMotion }

    func imageSize(for viewport: CGSize) -> CGSize {
        CGSize(width: viewport.width, height: viewport.height + (reduceMotion ? 0 : max(70, 2 * abs(clamp))))
    }

    func offset(for minY: CGFloat) -> CGFloat {
        guard !reduceMotion else { return 0 }
        let limit = abs(clamp)
        return min(max(-minY * strength, -limit), limit)
    }
}

struct TimelinePosterViewport: View {
    @MovieDetailTheme private var theme
    let path: String?
    let motion: TimelinePosterMotion

    var body: some View {
        Group {
            if motion.usesScrollGeometry {
                movingPoster
            } else {
                // Size only: this branch never reads a scroll coordinate or adds overhang.
                GeometryReader { geometry in
                    poster(pointSize: geometry.size)
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped()
                }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private var movingPoster: some View {
        GeometryReader { geometry in
            let viewport = geometry.size
            let imageSize = motion.imageSize(for: viewport)
            let offset = motion.offset(for: geometry.frame(in: .named(TimelinePosterCardView.coordinateSpaceName)).minY)
            poster(pointSize: imageSize)
                .scaledToFill()
                .frame(width: imageSize.width, height: imageSize.height)
                .position(x: viewport.width / 2, y: viewport.height / 2 + offset)
        }
    }

    @ViewBuilder
    private func poster(pointSize: CGSize) -> some View {
        if MovieMetadataPresentation.posterURL(path: path, width: .w500) != nil {
            PreparedPosterImage(path: path, pointSize: pointSize) { phase in
                switch phase {
                case .empty:
                    Rectangle().fill(theme.palette?.inset ?? Color.gray.opacity(0.2)).overlay { ProgressView() }
                case .success(let image):
                    image.resizable()
                case .failure:
                    fallback
                @unknown default:
                    fallback
                }
            }
        } else {
            fallback
        }
    }

    private var fallback: some View {
        Rectangle()
            .fill(theme.palette?.inset ?? Color.gray.opacity(0.18))
            .overlay {
                Image(systemName: "film")
                    .font(.largeTitle)
                    .foregroundStyle(theme.metadata)
            }
    }
}
