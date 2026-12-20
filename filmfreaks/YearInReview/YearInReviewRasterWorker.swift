import CoreFoundation
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// The two synchronous sections share one executor across windows. No retained
/// image or queued array of frames. A cancelled waiter exits before allocation.
actor YearInReviewRasterWorker {
    static let shared = YearInReviewRasterWorker()
    private typealias Layout = YearInReviewTicketLayout
    private typealias Failure = YearInReviewPreviewError

    func encode(_ content: YearInReviewCardContent, version: YearInReviewPreviewVersion) throws -> Data {
        try Task.checkCancellation()
        guard version == .current else { throw Failure.unavailable }
        return try autoreleasepool {
            let layout = try Layout.make(for: content)
            try Task.checkCancellation()
            guard let srgb = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(data: nil, width: Layout.width, height: Layout.height,
                                          bitsPerComponent: 8, bytesPerRow: Layout.width * 4, space: srgb,
                                          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
                throw Failure.unavailable
            }
            try YearInReviewTicketDrawing.draw(layout, in: context)
            try Task.checkCancellation()
            let data = NSMutableData()
            guard let image = context.makeImage(),
                  let destination = CGImageDestinationCreateWithData(
                    data as CFMutableData, UTType.png.identifier as CFString, 1, nil
                  ) else { throw Failure.unavailable }
            // A new bitmap has no source image, orientation, author or text properties.
            CGImageDestinationAddImage(destination, image, nil)
            guard CGImageDestinationFinalize(destination) else { throw Failure.unavailable }
            try Task.checkCancellation()
            return try YearInReviewCardPNG.fromLocalRaster(data as Data)
        }
    }

    func decode(_ png: Data) throws -> PreparedImageBitmap {
        try Task.checkCancellation()
        try YearInReviewCardPNG.checkForPreview(png)
        return try autoreleasepool {
            let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
            let opaque: [CGImageAlphaInfo] = [.none, .noneSkipFirst, .noneSkipLast]
            guard png.count <= Layout.width * Layout.height * 5,
                  let source = CGImageSourceCreateWithData(png as CFData, nil),
                  CGImageSourceGetType(source) as String? == UTType.png.identifier,
                  CGImageSourceGetCount(source) == 1, CGImageSourceGetStatus(source) == .statusComplete,
                  let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                  (info[kCGImagePropertyPixelWidth] as? NSNumber)?.intValue == Layout.width,
                  (info[kCGImagePropertyPixelHeight] as? NSNumber)?.intValue == Layout.height,
                  let image = CGImageSourceCreateImageAtIndex(source, 0, options),
                  CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete,
                  image.width == Layout.width, image.height == Layout.height,
                  image.colorSpace?.model == .rgb, image.bitsPerComponent == 8,
                  opaque.contains(image.alphaInfo) else {
                throw Failure.unavailable
            }
            try Task.checkCancellation()
            return PreparedImageBitmap(image: image)
        }
    }
}
