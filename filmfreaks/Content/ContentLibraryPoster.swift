internal import SwiftUI

/// The point size comes from the fixed list slot or the grid's measured 2:3 overlay.
struct ContentLibraryPoster: View {
    let path: String?
    let size: CGSize
    let style: MovieViewStyle
    let theme: ContentLibraryStyle

    var body: some View {
        Group {
            if MovieMetadataPresentation.posterURL(path: path, width: .w500) != nil {
                PreparedPosterImage(path: path, pointSize: size) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        fallback
                    case .empty:
                        placeholder
                    @unknown default:
                        placeholder
                    }
                }
            } else {
                fallback
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(RoundedRectangle(cornerRadius: theme.posterRadius, style: .continuous))
        .accessibilityHidden(true)
    }

    private var placeholder: some View {
        Rectangle().fill(theme.palette?.inset ?? .gray.opacity(style == .posterGrid ? 0.15 : 0.2))
    }

    private var fallback: some View {
        Rectangle()
            .fill(theme.palette?.inset ?? .gray.opacity(style == .cards ? 0.1 : 0.12))
            .overlay {
                Image(systemName: "film")
                    .font(.body)
                    .foregroundStyle(theme.metadata)
            }
    }
}
