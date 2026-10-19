import Foundation

nonisolated struct PosterImageRequest {
    let target: ImagePixelSize?
    let url: URL?

    /// URL-based existing poster consumers keep their interface. Only known
    /// TMDb poster URLs are resized; injected/local sources remain untouched.
    init(posterURL: URL?, pointSize: CGSize, displayScale: CGFloat, fillsBounds: Bool = false) {
        if let posterURL, posterURL.host?.lowercased() == "image.tmdb.org" {
            let parts = posterURL.path.split(separator: "/", maxSplits: 3)
            if parts.count == 4, parts[0] == "t", parts[1] == "p" {
                let sized = PosterImageRequest(path: String(parts[3]), pointSize: pointSize,
                                               displayScale: displayScale, fillsBounds: fillsBounds)
                target = sized.target
                url = sized.url
                return
            }
        }
        target = ImagePixelSize(pointSize: fillsBounds ? Self.coveringPosterSize(pointSize) : pointSize,
                                displayScale: displayScale)
        url = posterURL
    }

    init(path: String?, pointSize: CGSize, displayScale: CGFloat, fillsBounds: Bool = false) {
        target = ImagePixelSize(pointSize: fillsBounds ? Self.coveringPosterSize(pointSize) : pointSize,
                                displayScale: displayScale)
        let width = target?.width ?? 500
        let variant: MovieMetadataPresentation.PosterWidth
        switch width {
        case ...92: variant = .w92
        case ...185: variant = .w185
        case ...342: variant = .w342
        default: variant = .w500
        }
        url = MovieMetadataPresentation.posterURL(path: path, width: variant)
    }

    /// The existing worker fits both axes. For a cropped 2:3 poster, request its
    /// full bitmap envelope so a square/tall slot does not upscale the thumbnail.
    /// Existing fit callers keep their exact target contract by default.
    private static func coveringPosterSize(_ size: CGSize) -> CGSize {
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else { return size }
        let width = max(size.width, size.height * 2 / 3)
        return CGSize(width: width, height: width * 1.5)
    }
}
