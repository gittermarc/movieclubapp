import CoreGraphics
import CoreText
import Foundation

/// Opaque sRGB stock, two inks, a perforated edge and a tear-off stub.
/// No display scale, screen, font preference or presentation state is read.
nonisolated enum YearInReviewTicketDrawing {
    private nonisolated struct Ink {
        let paper = CGColor(srgbRed: 16 / 255, green: 29 / 255, blue: 49 / 255, alpha: 1)
        let cream = CGColor(srgbRed: 1, green: 241 / 255, blue: 210 / 255, alpha: 1)
        let accent: CGColor
        let fine: CGColor

        init(personal: Bool) {
            accent = personal
                ? CGColor(srgbRed: 129 / 255, green: 229 / 255, blue: 214 / 255, alpha: 1)
                : CGColor(srgbRed: 1, green: 178 / 255, blue: 103 / 255, alpha: 1)
            fine = personal
                ? CGColor(srgbRed: 52 / 255, green: 93 / 255, blue: 101 / 255, alpha: 1)
                : CGColor(srgbRed: 110 / 255, green: 84 / 255, blue: 66 / 255, alpha: 1)
        }
    }

    static func draw(_ layout: YearInReviewTicketLayout, in canvas: CGContext) throws {
        let ink = Ink(personal: layout.personal)
        canvas.saveGState()
        canvas.translateBy(x: 0, y: 1350)
        canvas.scaleBy(x: 1, y: -1)
        canvas.setFillColor(ink.paper)
        canvas.fill(CGRect(x: 0, y: 0, width: 1080, height: 1350))
        contours(layout, ink, canvas)
        for placement in layout.placements where placement.role == .filmCount {
            beams(around: placement.frame, ink, canvas)
        }
        canvas.restoreGState()

        canvas.textMatrix = .identity
        for placement in layout.placements {
            try Task.checkCancellation()
            switch placement.role {
            case .brand, .filmCount, .caption: canvas.setFillColor(ink.accent)
            case .heading, .cutoff, .filmLabel, .value: canvas.setFillColor(ink.cream)
            }
            canvas.textPosition = placement.origin
            CTLineDraw(placement.type.line, canvas)
        }
    }

    private static func contours(_ layout: YearInReviewTicketLayout, _ ink: Ink, _ canvas: CGContext) {
        canvas.setLineWidth(3)
        canvas.setStrokeColor(ink.fine)
        let edge = CGRect(x: 38, y: 38, width: 1004, height: 1274)
        canvas.addPath(CGPath(roundedRect: edge, cornerWidth: 42, cornerHeight: 42, transform: nil))
        canvas.strokePath()
        for y in layout.rules {
            canvas.strokeLineSegments(between: [CGPoint(x: 394, y: y), CGPoint(x: 686, y: y)])
        }
        canvas.setLineDash(phase: 0, lengths: [11, 12])
        canvas.strokeLineSegments(between: [CGPoint(x: 86, y: layout.tear), CGPoint(x: 994, y: layout.tear)])
        canvas.setLineDash(phase: 0, lengths: [])
        for x: CGFloat in [38, 1042] {
            let notch = CGRect(x: x - 27, y: layout.tear - 27, width: 54, height: 54)
            canvas.setFillColor(ink.paper)
            canvas.fillEllipse(in: notch.insetBy(dx: -3, dy: -3))
            canvas.addArc(center: CGPoint(x: x, y: layout.tear), radius: 27,
                          startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: x > 540)
            canvas.strokePath()
        }

        canvas.setFillColor(ink.fine)
        for hole in 0..<18 {
            let rect = CGRect(x: 85 + CGFloat(hole) * 52, y: 1259, width: 26, height: 17)
            canvas.addPath(CGPath(roundedRect: rect, cornerWidth: 4, cornerHeight: 4, transform: nil))
        }
        canvas.fillPath()
        canvas.setFillColor(ink.accent)
        for x: CGFloat in [282, 798] { star(x, 114, 15, canvas) }
        canvas.fill(CGRect(x: 100, y: 113, width: 146, height: 2))
        canvas.fill(CGRect(x: 834, y: 113, width: 146, height: 2))
        if layout.tear > 1000 {
            for x: CGFloat in [472, 540, 608] { star(x, 1172, x == 540 ? 33 : 16, canvas) }
        }
    }

    private static func star(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ canvas: CGContext) {
        canvas.move(to: CGPoint(x: x, y: y - radius))
        for index in 1..<8 {
            let angle = CGFloat(index) * .pi / 4
            let length = index.isMultiple(of: 2) ? radius : radius / 3
            canvas.addLine(to: CGPoint(x: x + sin(angle) * length, y: y - cos(angle) * length))
        }
        canvas.closePath()
        canvas.fillPath()
    }

    private static func beams(around frame: CGRect, _ ink: Ink, _ canvas: CGContext) {
        let tip = min(frame.minX - 40, 365)
        guard tip > 155 else { return }
        canvas.setStrokeColor(ink.fine)
        canvas.setLineWidth(4)
        canvas.setLineCap(.round)
        for offset: CGFloat in [-1, 0, 1] {
            let x = tip - abs(offset) * 32
            let outer = frame.midY + offset * 46
            let inner = frame.midY + offset * 25
            canvas.strokeLineSegments(between: [
                CGPoint(x: 108, y: outer), CGPoint(x: x, y: inner),
                CGPoint(x: 972, y: outer), CGPoint(x: 1080 - x, y: inner)
            ])
        }
    }
}
