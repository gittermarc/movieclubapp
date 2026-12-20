#if DEBUG && targetEnvironment(simulator)
import CoreFoundation
internal import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers
@testable import filmfreaks

/// Read the PNG independently of the preview decoder. The header, not a
/// converted output bitmap, establishes the absence of an alpha channel.
enum YearInReviewPNGProbe {
    enum Failure: Error { case format, metadata, color, bitmap }

    static func decode(_ png: Data) throws -> CGImage {
        try inspectChunks(png)
        let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        guard let source = CGImageSourceCreateWithData(png as CFData, nil),
              CGImageSourceGetCount(source) == 1,
              let image = CGImageSourceCreateImageAtIndex(source, 0, options),
              image.width == 1080, image.height == 1350,
              image.bitsPerComponent == 8 else { throw Failure.format }
        guard let space = image.colorSpace, space.model == .rgb else { throw Failure.color }
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let profile = properties?[kCGImagePropertyProfileName] as? String
        let name = space.name.map { $0 as String }
        guard name == (CGColorSpace.sRGB as String) || profile == "sRGB IEC61966-2.1" || profile == "sRGB" else {
            throw Failure.color
        }
        return image
    }

    private static func inspectChunks(_ data: Data) throws {
        let allowed: Set<String> = ["IHDR", "sRGB", "IDAT", "IEND"]
        let bytes = [UInt8](data)
        guard bytes.count >= 45, bytes.starts(with: [137, 80, 78, 71, 13, 10, 26, 10]),
              bytes[24] == 8, bytes[25] == 2 else { throw Failure.format }
        var index = 8
        var foundColor = false
        var foundPixels = false
        while bytes.count - index >= 12 {
            let size = bytes[index..<(index + 4)].reduce(0) { $0 * 256 + Int($1) }
            let type = String(decoding: bytes[(index + 4)..<(index + 8)], as: UTF8.self)
            guard size <= bytes.count - index - 12 else { throw Failure.format }
            guard allowed.contains(type) else { throw Failure.metadata }
            guard (type == "IHDR") == (index == 8), type != "IHDR" || size == 13 else { throw Failure.format }
            if type == "sRGB" {
                guard !foundColor, index == 33, size == 1, bytes[index + 8] == 0 else { throw Failure.color }
                foundColor = true
            }
            if type == "IDAT" {
                guard foundColor else { throw Failure.color }
                if size > 0 { foundPixels = true }
            }
            index += 12 + size
            if type == "IEND" {
                guard foundPixels, size == 0, index == bytes.count else { throw Failure.format }
                return
            }
        }
        throw Failure.format
    }

    /// Valid, opaque, correctly dimensioned but deliberately empty control.
    static func blankPNG() throws -> Data {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: 1080, height: 1350,
                  bitsPerComponent: 8, bytesPerRow: 0, space: space,
                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { throw Failure.bitmap }
        context.setFillColor(red: 16.0 / 255, green: 29.0 / 255, blue: 49.0 / 255, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 1080, height: 1350))
        let data = NSMutableData()
        guard let image = context.makeImage(),
              let target = CGImageDestinationCreateWithData(data as CFMutableData,
                  UTType.png.identifier as CFString, 1, nil) else { throw Failure.bitmap }
        CGImageDestinationAddImage(target, image, nil)
        guard CGImageDestinationFinalize(target) else { throw Failure.bitmap }
        // The negative control must have the same valid envelope as a real ticket.
        return try YearInReviewCardPNG.fromLocalRaster(data as Data)
    }
}
#endif
