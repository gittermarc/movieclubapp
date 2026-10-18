import Foundation

/// Physical pixels, deliberately separate from SwiftUI.Image's existing scale.
nonisolated struct ImagePixelSize: Hashable, Sendable {
    static let maximumDimension = 2_048
    private static let bucket = 32
    let width: Int
    let height: Int

    init?(pointSize: CGSize, displayScale: CGFloat) {
        guard pointSize.width.isFinite, pointSize.height.isFinite,
              displayScale.isFinite, pointSize.width > 0, pointSize.height > 0,
              displayScale > 0 else { return nil }
        self.init(pixelsWide: Self.pixels(pointSize.width, scale: displayScale),
                  pixelsHigh: Self.pixels(pointSize.height, scale: displayScale))
    }

    init?(pixelsWide: Int, pixelsHigh: Int) {
        guard pixelsWide > 0, pixelsHigh > 0 else { return nil }
        width = Self.normalized(pixelsWide)
        height = Self.normalized(pixelsHigh)
    }

    private static func pixels(_ points: CGFloat, scale: CGFloat) -> Int {
        let pixels = min(CGFloat(maximumDimension), points * scale)
        return max(1, Int(pixels.rounded(.up)))
    }

    private static func normalized(_ value: Int) -> Int {
        let bounded = min(value, maximumDimension)
        return ((bounded + bucket - 1) / bucket) * bucket
    }
}
