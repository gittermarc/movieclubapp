#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation

/// Read physical pixels in a known RGBA order. Sample away from the border
/// and perforations. Do not depend on device scale or exact edge smoothing.
struct YearInReviewInkProbe {
    private struct RGB {
        let red: Int
        let green: Int
        let blue: Int

        init(_ r: Int, _ g: Int, _ b: Int) {
            red = r
            green = g
            blue = b
        }

        func near(_ other: RGB) -> Bool {
            abs(red - other.red) < 9 && abs(green - other.green) < 9 && abs(blue - other.blue) < 9
        }

        var luminance: Double {
            func linear(_ byte: Int) -> Double {
                let channel = Double(byte) / 255
                return channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
        }
    }

    private(set) var hasOpaqueSamples = true
    private(set) var backgroundSamples = 0
    private(set) var creamSamples = 0
    private(set) var accentSamples = 0
    private(set) var headerRows = 0
    private(set) var countRows = 0
    private(set) var highlightRows = 0
    private var lowerRowInk: [Int] = []
    private var inkRows = Set<Int>()
    private var lightestBackground = 0.0
    private var darkestInk = 1.0

    var contrast: Double { (darkestInk + 0.05) / (lightestBackground + 0.05) }

    func hasContent(highlights: Int) -> Bool {
        hasOpaqueSamples && backgroundSamples > 3000 && creamSamples > 80 && accentSamples > 40
            && contrast >= 7 && headerRows >= 15 && countRows >= 13
            && (highlights == 0 || highlightRows >= 12)
    }

    /// Catch a renderer that keeps painting the same attractive card for
    /// different choices. Only compare within the same simulator session.
    func differsFrom(_ other: Self) -> Bool {
        let rows = zip(lowerRowInk, other.lowerRowInk)
        return rows.reduce(0) { $0 + abs($1.0 - $1.1) } > 90
    }

    func hasText(in frame: CGRect) -> Bool {
        inkRows.contains { CGFloat($0) >= frame.minY && CGFloat($0) < frame.maxY }
    }

    init?(image: CGImage, personal: Bool, highlights: Int) {
        let info = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        guard image.width == 1080, image.height == 1350,
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: 1080, height: 1350,
                  bitsPerComponent: 8, bytesPerRow: 4320, space: space, bitmapInfo: info) else { return nil }
        context.setBlendMode(.copy)
        context.draw(image, in: CGRect(x: 0, y: 0, width: 1080, height: 1350))
        guard let data = context.data else { return nil }
        let pixels = data.assumingMemoryBound(to: UInt8.self)
        let background = RGB(16, 29, 49)
        let cream = RGB(255, 241, 210)
        let accent = personal ? RGB(129, 229, 214) : RGB(255, 178, 103)
        let countBand = highlights == 0 ? 490..<1080 : 350..<810
        for y in stride(from: 76, to: 1230, by: 4) {
            var ink = 0
            for x in stride(from: 156, to: 924, by: 4) {
                let offset = y * context.bytesPerRow + x * 4
                if pixels[offset + 3] != 255 { hasOpaqueSamples = false }
                let color = RGB(Int(pixels[offset]), Int(pixels[offset + 1]), Int(pixels[offset + 2]))
                if color.near(background) {
                    backgroundSamples += 1
                    lightestBackground = max(lightestBackground, color.luminance)
                } else if color.near(cream) || color.near(accent) {
                    ink += 1
                    if color.near(cream) { creamSamples += 1 } else { accentSamples += 1 }
                    darkestInk = min(darkestInk, color.luminance)
                }
            }
            if y >= 810 { lowerRowInk.append(ink) }
            guard ink >= 3 else { continue }
            inkRows.insert(y)
            if y < 350 { headerRows += 1 }
            if countBand.contains(y) { countRows += 1 }
            if y >= 810 { highlightRows += 1 }
        }
        withExtendedLifetime(context) {}
    }
}
#endif
