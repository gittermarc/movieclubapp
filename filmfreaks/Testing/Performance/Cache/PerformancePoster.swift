#if DEBUG
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

/// Preparation only. Sixteen geometric motifs in each of the app's four
/// poster sizes. The benchmark reads actual JPEG bytes and uses ImageIO.
nonisolated enum PerformancePoster {
    static func write(index: Int, width: Int, to file: URL) throws {
        let height = width * 3 / 2
        let space = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(data: nil, width: width, height: height,
            bitsPerComponent: 8, bytesPerRow: 0, space: space,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
            throw CocoaError(.fileWriteUnknown)
        }
        context.scaleBy(x: CGFloat(width) / 500, y: CGFloat(height) / 750)
        let hue = CGFloat(index + 1) / 17
        context.setFillColor(red: 0.1, green: 0.18 * hue, blue: 0.28, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 500, height: 750))
        for layer in 0..<72 {
            let t = CGFloat(layer) / 72
            let x = CGFloat((layer * 37 + index * 103) % 500)
            let y = CGFloat((layer * 53 + index * 61) % 750)
            let radius = CGFloat(12 + (layer * 13 + index * 29) % 121)
            context.setFillColor(red: 1 - t, green: hue, blue: t, alpha: 0.45)
            context.fillEllipse(in: CGRect(x: x - radius, y: y - radius,
                                           width: 2 * radius, height: 2 * radius))
        }
        guard let image = context.makeImage(),
              let destination = CGImageDestinationCreateWithURL(file as CFURL,
                    UTType.jpeg.identifier as CFString, 1, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        CGImageDestinationAddImage(destination, image,
            [kCGImageDestinationLossyCompressionQuality: 0.86] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
    }
}
#endif
