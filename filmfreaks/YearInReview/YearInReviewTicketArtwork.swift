import CoreFoundation
import CoreGraphics
import Foundation

nonisolated enum YearInReviewTicketArtwork {
    static func draw(_ layout: YearInReviewTicketLayout, _ ink: YearInReviewTicketInk,
                     _ image: CGImage, in canvas: CGContext) throws {
        guard let digits = layout.placements.first(where: { $0.role == .filmCount }) else {
            throw YearInReviewPreviewError.unavailable
        }
        let panel = layout.stage.panel
        canvas.saveGState()
        defer { canvas.restoreGState() }
        canvas.clip(to: panel)
        canvas.interpolationQuality = .high
        try Task.checkCancellation()
        if let frame = layout.stage.cover {
            try burst(behind: digits.frame, stage: layout.stage, ink: ink, in: canvas)
            try Task.checkCancellation()
            poster(image, frame: frame, ink: ink, in: canvas)
        } else {
            place(image, in: layout.stage.auditorium, on: canvas)
            glints(around: digits.frame, width: panel.width, ink: ink, in: canvas)
        }
    }

    private static func place(_ image: CGImage, in rect: CGRect, on canvas: CGContext) {
        canvas.saveGState()
        canvas.translateBy(x: rect.minX, y: rect.maxY)
        canvas.scaleBy(x: 1, y: -1)
        canvas.draw(image, in: CGRect(origin: .zero, size: rect.size))
        canvas.restoreGState()
    }

    private static func glints(around digits: CGRect, width: CGFloat, ink: YearInReviewTicketInk, in canvas: CGContext) {
        let start = min(digits.minX - 40, 446)
        guard start > 264 else { return }
        canvas.setStrokeColor(ink.screen)
        canvas.setLineWidth(4)
        for offset: CGFloat in [-1, 0, 1] {
            let outer = start - (offset == 0 ? 86 : 68)
            let x = start + abs(offset) * 5
            let y = digits.midY + offset * 22
            let end = digits.midY + offset * 45
            canvas.strokeLineSegments(between: [
                CGPoint(x: x, y: y), CGPoint(x: outer, y: end),
                CGPoint(x: width - x, y: y), CGPoint(x: width - outer, y: end)
            ])
        }
    }

    private static func burst(behind digits: CGRect, stage: YearInReviewTicketStage,
                              ink: YearInReviewTicketInk, in canvas: CGContext) throws {
        let center = CGPoint(x: digits.midX, y: digits.midY)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let light = CGGradient(colorsSpace: space, colors: [ink.glow, ink.paper] as CFArray,
                                     locations: nil) else { throw YearInReviewPreviewError.unavailable }
        canvas.drawRadialGradient(light, startCenter: center, startRadius: 64, endCenter: center,
                                  endRadius: 668, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        canvas.setStrokeColor(ink.accent)
        canvas.setLineWidth(2)
        canvas.setAlpha(0.35)
        let radius = max(198, hypot(digits.width, digits.height) / 2 + 16)
        // A rounded quiet zone protects even the longer personal legend.
        canvas.saveGState()
        let band = CGRect(x: stage.clearArea.minX - 30, y: stage.labelY - 43,
                          width: stage.clearArea.width + 60, height: 86)
        canvas.addRect(stage.panel)
        canvas.addPath(CGPath(roundedRect: band, cornerWidth: 42, cornerHeight: 42, transform: nil))
        canvas.clip(using: .evenOdd)
        for index in 0..<124 {
            let radians = CGFloat(index) * .pi / 62
            let start = radius + CGFloat(index % 3) * 9
            canvas.move(to: CGPoint(x: center.x + cos(radians) * start, y: center.y + sin(radians) * start))
            canvas.addLine(to: CGPoint(x: center.x + cos(radians) * 1100, y: center.y + sin(radians) * 1100))
        }
        canvas.strokePath()
        canvas.restoreGState()
        canvas.setAlpha(1)
        canvas.setFillColor(ink.cream)
        YearInReviewTicketDrawing.star(57, center.y - 85, 16, canvas)
        canvas.setFillColor(ink.accent)
        let sparkle = stage.geometry == .story ? stage.clearArea.maxX + 8 : 609
        YearInReviewTicketDrawing.star(sparkle, center.y + 48, stage.geometry == .story ? 8 : 18, canvas)
        canvas.fill(CGRect(x: 0, y: stage.panel.minY, width: stage.panel.width, height: 2))
    }

    private static func poster(_ image: CGImage, frame: CGRect, ink: YearInReviewTicketInk, in canvas: CGContext) {
        canvas.translateBy(x: frame.midX, y: frame.midY)
        canvas.rotate(by: YearInReviewTicketStage.tilt)
        let border = CGRect(x: -frame.width / 2, y: -frame.height / 2, width: frame.width, height: frame.height)
        canvas.saveGState()
        canvas.setShadow(offset: CGSize(width: 4, height: -8), blur: 15, color: ink.screen)
        canvas.setFillColor(ink.cream)
        canvas.fill(border)
        canvas.restoreGState()
        let inner = border.insetBy(dx: 10, dy: 10)
        let scale = min(inner.width / CGFloat(image.width), inner.height / CGFloat(image.height))
        let w = CGFloat(image.width) * scale
        let h = CGFloat(image.height) * scale
        place(image, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h), on: canvas)
    }
}
