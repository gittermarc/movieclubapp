import CoreFoundation
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers
internal import UIKit

/// The two synchronous sections share one executor across windows. No retained
/// image or queued array of frames. A cancelled waiter exits before allocation.
actor YearInReviewRasterWorker {
    static let shared = YearInReviewRasterWorker()
    private typealias Layout = YearInReviewTicketLayout
    private typealias Failure = YearInReviewPreviewError

    /// Ask UIKit only for the existing catalog handle. No drawing, resizing,
    /// pixel access or ImageIO decode occurs on the main actor.
    @MainActor
    static func cinema() throws -> PreparedImageBitmap {
        try Task.checkCancellation()
        guard let asset = UIImage(named: "FilmjahrKinosaal", in: .main, compatibleWith: nil),
              asset.imageOrientation == .up, let source = asset.cgImage,
              source.width == 1774, source.height == 887 else { throw Failure.unavailable }
        return PreparedImageBitmap(image: source)
    }

    func encode(_ content: YearInReviewCardContent, version: YearInReviewPreviewVersion,
                cover: PreparedImageBitmap?, geometry: YearInReviewCardGeometry) async throws -> Data {
        try Task.checkCancellation()
        guard version == .current else { throw Failure.unavailable }
        let art: PreparedImageBitmap
        if let cover {
            art = cover
        } else {
            art = try await Self.cinema()
        }
        // No suspension between layout, first pixel read, drawing and PNG
        // finalization. All windows still share one serial raster executor.
        try Task.checkCancellation()
        return try autoreleasepool {
            let layout = try Layout.make(for: content, hasCover: cover != nil, geometry: geometry)
            try Task.checkCancellation()
            guard let srgb = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(data: nil, width: geometry.width, height: geometry.height,
                                          bitsPerComponent: 8, bytesPerRow: geometry.bytesPerRow, space: srgb,
                                          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
                throw Failure.unavailable
            }
            try YearInReviewTicketDrawing.draw(layout, in: context, artwork: art.image)
            try Task.checkCancellation()
            let data = NSMutableData()
            guard let image = context.makeImage(),
                  let destination = CGImageDestinationCreateWithData(
                    data as CFMutableData, UTType.png.identifier as CFString, 1, nil
                  ) else { throw Failure.unavailable }
            // A new bitmap has no source image, orientation, author or text properties.
            try Task.checkCancellation()
            CGImageDestinationAddImage(destination, image, nil)
            try Task.checkCancellation()
            guard CGImageDestinationFinalize(destination) else { throw Failure.unavailable }
            try Task.checkCancellation()
            return try YearInReviewCardPNG.fromLocalRaster(data as Data, geometry: geometry)
        }
    }

    func decode(_ png: Data, geometry: YearInReviewCardGeometry) throws -> PreparedImageBitmap {
        try Task.checkCancellation()
        try YearInReviewCardPNG.checkForPreview(png, geometry: geometry)
        return try autoreleasepool {
            let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
            let opaque: [CGImageAlphaInfo] = [.none, .noneSkipFirst, .noneSkipLast]
            guard png.count <= geometry.maxPNGBytes,
                  let source = CGImageSourceCreateWithData(png as CFData, nil),
                  CGImageSourceGetType(source) as String? == UTType.png.identifier,
                  CGImageSourceGetCount(source) == 1, CGImageSourceGetStatus(source) == .statusComplete,
                  let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                  (info[kCGImagePropertyPixelWidth] as? NSNumber)?.intValue == geometry.width,
                  (info[kCGImagePropertyPixelHeight] as? NSNumber)?.intValue == geometry.height
            else { throw Failure.unavailable }
            try Task.checkCancellation()
            guard let image = CGImageSourceCreateImageAtIndex(source, 0, options),
                  CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete,
                  geometry.matches(image),
                  image.colorSpace?.model == .rgb, image.bitsPerComponent == 8,
                  opaque.contains(image.alphaInfo) else {
                throw Failure.unavailable
            }
            try Task.checkCancellation()
            return PreparedImageBitmap(image: image)
        }
    }
}
