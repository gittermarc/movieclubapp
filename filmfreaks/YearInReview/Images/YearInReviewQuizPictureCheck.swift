import CoreGraphics
import Foundation

/// A quiz may have distinct local paths for visually identical covers. Hold
/// back the whole group until its visible crops have been checked together.
/// Only the decision survives this comparison. No source pixels are retained.
nonisolated enum YearInReviewQuizPictureCheck: Equatable, Sendable {
    case clear, pending, comparing(UUID), useTitles

    @concurrent
    static func canDisplay(_ bitmaps: [PreparedImageBitmap]) async -> Bool {
        guard bitmaps.count > 1 else { return true }
        var crops: [Data] = []
        for bitmap in bitmaps {
            guard !Task.isCancelled, let sample = crop(bitmap.image) else { return false }
            if crops.contains(where: { looksLike($0, sample) }) { return false }
            crops.append(sample)
        }
        return !Task.isCancelled
    }

    /// Compare the same centered 2:3 aspect-fill cutout as the poster view.
    /// Normalization removes differences in backing format, padding and size.
    private static func crop(_ image: CGImage) -> Data? {
        let width = 24
        let height = 36
        let stride = 4 * width
        let flags = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        guard image.width > 0, image.height > 0, let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: stride, space: space, bitmapInfo: flags) else { return nil }
        let frame = CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height))
        let scale = max(frame.width / CGFloat(image.width), frame.height / CGFloat(image.height))
        let w = CGFloat(image.width) * scale
        let h = CGFloat(image.height) * scale
        context.clear(frame)
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: (frame.width - w) / 2, y: (frame.height - h) / 2,
                                       width: w, height: h))
        guard let bytes = context.data else { return nil }
        return Data(bytes: bytes, count: stride * height)
    }

    /// Allow a mean difference of two byte levels across the four channels
    /// for differently encoded variants of one cover.
    private static func looksLike(_ lhs: Data, _ rhs: Data) -> Bool {
        var budget = 2 * lhs.count
        for (a, b) in zip(lhs, rhs) {
            budget -= abs(Int(a) - Int(b))
            if budget < 0 { return false }
        }
        return true
    }
}
