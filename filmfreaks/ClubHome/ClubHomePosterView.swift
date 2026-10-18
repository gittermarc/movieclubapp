internal import SwiftUI

struct ClubHomePosterView: View {
    let path: String?
    let pointWidth: CGFloat
    let requestIdentity: String
    @Environment(\.displayScale) private var displayScale
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        let request = PosterImageRequest(path: path,
            pointSize: CGSize(width: pointWidth, height: pointWidth * 1.5), displayScale: displayScale)
        Rectangle()
            .fill(Color(.tertiarySystemFill))
            .overlay {
                CachedAsyncImage(url: request.url, targetPixelSize: request.target,
                                 requestIdentity: requestIdentity) { phase in
                    switch phase {
                    case .success(let image): image.resizable().scaledToFit()
                    case .empty:
                        if request.url != nil {
                            if accessibility.reduceMotion {
                                Image(systemName: "photo").foregroundStyle(.secondary)
                            } else {
                                ProgressView().controlSize(.small)
                            }
                        } else {
                            fallback
                        }
                    case .failure: fallback
                    @unknown default: fallback
                    }
                }
            }
            .aspectRatio(2.0 / 3.0, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius))
            .accessibilityHidden(true)
    }

    private var fallback: some View {
        Image(systemName: "film")
            .font(.title2)
            .foregroundStyle(.secondary)
    }
}
