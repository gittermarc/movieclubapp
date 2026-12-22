#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import CoreText
import Foundation
@testable import filmfreaks

/// Independent glyph mask over the decoded PNG. An illustrated stock, cinema
/// seats or a colourful cover cannot satisfy a line by sharing its y coordinate.
struct YearInReviewInkProbe {
    private(set) var hasOpaqueSamples = true
    private(set) var backgroundSamples = 0
    private(set) var creamSamples = 0
    private(set) var accentSamples = 0
    private(set) var headerRows = 0
    private(set) var countRows = 0
    private(set) var highlightRows = 0
    private(set) var contrast = 21.0
    private var lowerRowInk: [Int]
    private var visible: [CGRect] = []
    private let expected: Int
    private let fields: Int

    func hasContent(highlights: Int) -> Bool {
        hasOpaqueSamples && backgroundSamples > 3000 && creamSamples > 80 && accentSamples > 40
            && contrast >= 7 && headerRows >= 15 && countRows >= 13
            && (highlights == 0 || highlightRows >= 12)
            && visible.count == expected && fields == highlights
    }

    func differsFrom(_ other: Self) -> Bool {
        let rows = zip(lowerRowInk, other.lowerRowInk)
        return rows.reduce(0) { $0 + abs($1.0 - $1.1) } > 90
    }

    func hasText(in frame: CGRect) -> Bool { visible.contains(frame) }

    static func context(_ geometry: YearInReviewCardGeometry) -> CGContext? {
        let info = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        return CGContext(data: nil, width: geometry.width, height: geometry.height, bitsPerComponent: 8,
                         bytesPerRow: geometry.bytesPerRow, space: space, bitmapInfo: info)
    }

    init?(image: CGImage, layout: YearInReviewTicketLayout) {
        let geometry = layout.geometry
        let rowBytes = geometry.bytesPerRow
        lowerRowInk = [Int](repeating: 0, count: geometry.height)
        expected = layout.placements.count
        fields = layout.placements.filter { line in
            if case .caption = line.role { return true }
            return false
        }.count
        guard image.width == geometry.width, image.height == geometry.height,
              let actual = Self.context(geometry), let glyphs = Self.context(geometry) else { return nil }
        let bounds = geometry.bounds
        actual.setBlendMode(.copy)
        actual.draw(image, in: bounds)
        glyphs.clear(bounds)
        glyphs.textMatrix = .identity
        let ink = YearInReviewTicketInk(personal: layout.personal)
        for placement in layout.placements {
            glyphs.textPosition = placement.origin(in: geometry)
            glyphs.setFillColor(ink.color(for: placement.role, cinema: layout.stage.cover == nil))
            CTLineDraw(placement.type.line, glyphs)
        }
        guard let imageData = actual.data, let glyphData = glyphs.data else { return nil }
        let pixels = imageData.assumingMemoryBound(to: UInt8.self)
        let mask = glyphData.assumingMemoryBound(to: UInt8.self)
        let navy = RGB(16, 29, 49)
        let cream = RGB(255, 241, 210)
        let accent = layout.personal ? RGB(129, 229, 214) : RGB(255, 178, 103)
        for y in stride(from: 4, to: geometry.height - 2, by: 4) {
            for x in stride(from: 4, to: geometry.width - 2, by: 4) {
                let offset = rowBytes * y + x * 4
                if pixels[offset + 3] != 255 { hasOpaqueSamples = false }
                let color = RGB(pixels, offset)
                if color.near(navy) { backgroundSamples += 1 }
                if color.near(cream) { creamSamples += 1 }
                if color.near(accent) { accentSamples += 1 }
            }
        }
        for item in layout.placements {
            guard geometry.safeArea.contains(item.frame) else { return nil }
            var line = LineSamples()
            for y in stride(from: Int(item.frame.minY), to: Int(item.frame.maxY), by: 2) {
                let before = line.found
                for x in stride(from: Int(item.frame.minX), to: Int(item.frame.maxX), by: 2) {
                    line.read(pixels: pixels, mask: mask, offset: rowBytes * y + x * 4, rowBytes: rowBytes)
                }
                let hits = line.found - before
                if hits > 0 {
                    switch item.role {
                    case .brand, .heading: headerRows += 1
                    case .filmCount, .filmLabel: countRows += 1
                    case .value, .caption:
                        highlightRows += 1
                        lowerRowInk[y] += hits
                    case .cutoff: break
                    }
                }
            }
            contrast = min(contrast, line.ratio)
            if line.present { visible.append(item.frame) }
        }
        withExtendedLifetime((glyphs, actual)) {}
    }
}

private struct LineSamples {
    private var expected = 0
    private(set) var found = 0
    private var darkestInk = 1.0
    private var lightestInk = 0.0
    private var darkestGround = 1.0
    private var lightestGround = 0.0

    mutating func read(pixels: UnsafePointer<UInt8>, mask: UnsafePointer<UInt8>, offset: Int, rowBytes: Int) {
        let alpha = mask[offset + 3]
        if alpha >= 254 {
            expected += 1
            let sample = RGB(pixels, offset)
            guard sample.near(RGB(mask, offset)) else { return }
            found += 1
            let light = sample.luminance
            darkestInk = min(darkestInk, light)
            lightestInk = max(lightestInk, light)
        } else if alpha == 0, mask[offset - 1] == 0, mask[offset + 7] == 0,
                  mask[offset + 3 - rowBytes] == 0, mask[offset + 3 + rowBytes] == 0 {
            // Use the actual image in the same line box, clear of the
            // antialiasing edge. This includes the illustrated screen.
            let light = RGB(pixels, offset).luminance
            darkestGround = min(darkestGround, light)
            lightestGround = max(lightestGround, light)
        }
    }

    var present: Bool { expected >= 8 && found * 10 >= expected * 9 }
    var ratio: Double {
        guard present, darkestGround <= lightestGround else { return 0 }
        let darkOnLight = (darkestGround + 0.05) / (lightestInk + 0.05)
        let lightOnDark = (darkestInk + 0.05) / (lightestGround + 0.05)
        return max(darkOnLight, lightOnDark)
    }
}

private struct RGB {
    let red: Int
    let green: Int
    let blue: Int

    init(_ r: Int, _ g: Int, _ b: Int) {
        red = r
        green = g
        blue = b
    }

    init(_ p: UnsafePointer<UInt8>, _ i: Int) {
        self.init(Int(p[i]), Int(p[i + 1]), Int(p[i + 2]))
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
#endif
