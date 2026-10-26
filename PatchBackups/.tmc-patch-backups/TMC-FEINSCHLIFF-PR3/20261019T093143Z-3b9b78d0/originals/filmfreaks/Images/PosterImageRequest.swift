import Foundation

nonisolated struct PosterImageRequest {
    let target: ImagePixelSize?
    let url: URL?

    init(path: String?, pointSize: CGSize, displayScale: CGFloat) {
        target = ImagePixelSize(pointSize: pointSize, displayScale: displayScale)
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
}
