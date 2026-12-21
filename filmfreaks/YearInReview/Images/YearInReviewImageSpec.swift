import Foundation
import CoreGraphics

nonisolated enum YearInReviewImageKind: Hashable, Sendable {
    case poster
    case backdrop
    case portrait(personID: Int)
}

/// The request identity includes the crop's pixel budget, independent of
/// which cache variant eventually supplies its bytes.
nonisolated struct YearInReviewImageSpec: Hashable, Sendable {
    let kind: YearInReviewImageKind
    let target: ImagePixelSize

    init?(kind: YearInReviewImageKind, pointSize: CGSize, displayScale: CGFloat) {
        guard pointSize.width.isFinite, pointSize.height.isFinite,
              pointSize.width > 0, pointSize.height > 0 else { return nil }
        let pixels: ImagePixelSize?
        switch kind {
        case .poster:
            pixels = PosterImageRequest(path: nil, pointSize: pointSize, displayScale: displayScale,
                                        fillsBounds: true).target
        case .backdrop:
            pixels = Self.cover(pointSize, aspect: 16.0 / 9.0, scale: displayScale)
        case .portrait(let personID):
            guard personID > 0 else { return nil }
            // A circular crop needs the full width of the vertical profile.
            pixels = Self.cover(pointSize, aspect: 2.0 / 3.0, scale: displayScale)
        }
        guard let pixels else { return nil }
        self.kind = kind
        target = pixels
    }

    /// The preparation worker fits both axes. Preserve enough pixels on the
    /// short side for a later aspect-fill crop, subject to the shared cap.
    private static func cover(_ slot: CGSize, aspect: CGFloat, scale: CGFloat) -> ImagePixelSize? {
        let width = max(slot.width, slot.height * aspect)
        return ImagePixelSize(pointSize: CGSize(width: width, height: width / aspect), displayScale: scale)
    }
}
