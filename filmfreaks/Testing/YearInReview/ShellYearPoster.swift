#if DEBUG && targetEnvironment(simulator)
import CoreFoundation
import CoreGraphics
import CoreText
import Foundation

/// Keys are the suffixes of the dated September-fixture UUIDs. The images
/// are drawn on demand, in the requested pixel budget, with no bundle assets.
nonisolated enum ShellYearPoster: UInt8, CaseIterable, Sendable {
    case bridge = 11, harbor, tide, mist, light
    case dike = 21, sand, shore, ice

    var path: String { "/tmc-year-\(rawValue).png" }

    private var design: (title: String, sky: Int, sunset: Int, ink: Int) {
        switch self {
        case .bridge: ("BRÜCKE", 0x095574, 0x9DE4D9, 0x092238)
        case .harbor: ("HAFEN", 0x960E27, 0xFF512D, 0x210F25)
        case .tide: ("FLUT", 0xEB543B, 0xFFC368, 0x053640)
        case .mist: ("NEBEL", 0x3B1647, 0xEF4E94, 0x1B1535)
        case .light: ("LICHT", 0x2BB0CA, 0xF9E67A, 0x14444E)
        case .dike: ("DEICH", 0x566153, 0xF79546, 0x193E42)
        case .sand: ("SAND", 0xBB3529, 0xF9D794, 0x65272A)
        case .shore: ("STRAND", 0x715DBB, 0xF4A8A2, 0x1E3259)
        case .ice: ("EIS", 0x1A4587, 0x74DDE5, 0x0F2A57)
        }
    }

    @concurrent
    func render(_ target: ImagePixelSize) async throws -> PreparedImageBitmap {
        try Task.checkCancellation()
        let half = min(target.width / 2, target.height / 3)
        let space = CGColorSpaceCreateDeviceRGB()
        guard half > 0, let context = CGContext(
            data: nil, width: 2 * half, height: 3 * half, bitsPerComponent: 8, bytesPerRow: 0,
            space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { throw CocoaError(.coderInvalidValue) }
        let scale = CGFloat(half) / 150
        context.scaleBy(x: scale, y: scale)
        let poster = design
        let art = ShellYearPosterCanvas(canvas: context, ink: poster.ink)
        let sky = [art.color(poster.sunset), art.color(poster.sky)] as CFArray
        guard let gradient = CGGradient(colorsSpace: space, colors: sky, locations: nil) else {
            throw CocoaError(.coderInvalidValue)
        }
        context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 145), end: CGPoint(x: 0, y: 450),
                                   options: .drawsBeforeStartLocation)
        switch self {
        case .bridge: art.bridge()
        case .harbor: art.harbor()
        case .tide: art.tide()
        case .mist: art.mist()
        case .light: art.light()
        case .dike, .sand, .shore, .ice: art.coast(self)
        }
        art.rect(0, 0, 300, 103, poster.ink)
        let face = self == .tide || self == .light ? "PlayfairDisplay-Italic" : "BebasNeue-Regular"
        art.title(poster.title, face: face, tint: self == .mist ? 0xFFCE49 : 0xFFF4D7)
        try Task.checkCancellation()
        guard let result = context.makeImage() else { throw CocoaError(.coderInvalidValue) }
        return PreparedImageBitmap(image: result)
    }
}

/// All illustrations use a 300 × 450 coordinate system with the origin at the foot.
nonisolated struct ShellYearPosterCanvas {
    let canvas: CGContext
    let ink: Int

    func color(_ rgb: Int, alpha: CGFloat = 1) -> CGColor {
        CGColor(red: CGFloat((rgb >> 16) & 255) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                blue: CGFloat(rgb & 255) / 255, alpha: alpha)
    }

    func rect(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ rgb: Int) {
        canvas.setFillColor(color(rgb))
        canvas.fill(CGRect(x: x, y: y, width: width, height: height))
    }

    func sun(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ rgb: Int) {
        canvas.setFillColor(color(rgb))
        canvas.fillEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
    }

    func shape(_ rgb: Int, _ points: [(CGFloat, CGFloat)]) {
        canvas.setFillColor(color(rgb))
        canvas.addLines(between: points.map { CGPoint(x: $0.0, y: $0.1) })
        canvas.closePath()
        canvas.fillPath()
    }

    func title(_ text: String, face: String, tint: Int) {
        let font = CTFontCreateWithName(face as CFString, 96, nil)
        let string = NSAttributedString(string: text, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String): true
        ])
        let line = CTLineCreateWithAttributedString(string as CFAttributedString)
        let bounds = CTLineGetBoundsWithOptions(line, [.useGlyphPathBounds])
        let scale = min(255 / max(1, bounds.width), 71 / max(1, bounds.height))
        canvas.setFillColor(color(tint))
        canvas.translateBy(x: 150, y: 57)
        canvas.scaleBy(x: scale, y: scale)
        canvas.textMatrix = .identity
        canvas.textPosition = CGPoint(x: -bounds.midX, y: -bounds.midY)
        CTLineDraw(line, canvas)
    }
}
#endif
