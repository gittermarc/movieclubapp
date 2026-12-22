import CoreGraphics
import CoreText
import Foundation

/// Header, stage and stub are painted in top-left coordinates. Only the
/// selected, already measured glyphs use Core Text's upward baselines.
nonisolated enum YearInReviewTicketDrawing {
    private typealias Ticket = YearInReviewTicketLayout
    private typealias Ink = YearInReviewTicketInk

    static func draw(_ layout: YearInReviewTicketLayout, in canvas: CGContext, artwork: CGImage) throws {
        try stock(layout, in: canvas, artwork: artwork)
        let ink = Ink(personal: layout.personal)
        canvas.textMatrix = .identity
        for line in layout.placements {
            try Task.checkCancellation()
            canvas.setFillColor(ink.color(for: line.role, cinema: layout.stage.cover == nil))
            canvas.textPosition = line.origin(in: layout.geometry)
            CTLineDraw(line.type.line, canvas)
        }
    }

    /// The stock itself contains no typography. Tests use it as the negative
    /// control for a vivid, correctly sized image with all the text removed.
    static func stock(_ layout: YearInReviewTicketLayout, in canvas: CGContext, artwork: CGImage) throws {
        guard canvas.width == layout.geometry.width, canvas.height == layout.geometry.height else {
            throw YearInReviewPreviewError.unavailable
        }
        let ink = Ink(personal: layout.personal)
        canvas.saveGState()
        defer { canvas.restoreGState() }
        canvas.translateBy(x: 0, y: layout.geometry.bounds.maxY)
        canvas.scaleBy(x: 1, y: -1)
        canvas.setFillColor(ink.paper)
        canvas.fill(layout.geometry.bounds)
        if layout.geometry == .story { YearInReviewTicketFrieze.crown(ink, in: canvas) }
        marquee(ink, canvas, at: layout.stage.brandY)
        try YearInReviewTicketArtwork.draw(layout, ink, artwork, in: canvas)
        try Task.checkCancellation()
        stub(layout, ink, canvas)
    }

    private static func marquee(_ ink: Ink, _ canvas: CGContext, at center: CGFloat) {
        canvas.setFillColor(ink.accent)
        for x: CGFloat in [254, 826] { star(x, center, 19, canvas) }
        for y: CGFloat in [center - 10, center, center + 10] {
            let length: CGFloat = y == center ? 146 : 108
            canvas.fill(CGRect(x: 68, y: y, width: length, height: 2))
            canvas.fill(CGRect(x: 1012 - length, y: y, width: length, height: 2))
        }
    }

    private static func stub(_ layout: Ticket, _ ink: Ink, _ canvas: CGContext) {
        let top = layout.tear
        canvas.setFillColor(ink.cream)
        canvas.fill(CGRect(x: 0, y: top, width: layout.geometry.bounds.width, height: layout.geometry.bounds.maxY - top))
        canvas.setFillColor(ink.paper)
        for edge: CGFloat in [0, layout.geometry.bounds.width] {
            canvas.fillEllipse(in: CGRect(x: edge - 27, y: top - 27, width: 54, height: 54))
        }
        for x in stride(from: 36, through: 1044, by: 36) {
            canvas.fillEllipse(in: CGRect(x: CGFloat(x) - 7, y: top - 7, width: 14, height: 14))
        }

        canvas.setFillColor(ink.deep)
        if let date = layout.placements.first(where: { $0.role == .cutoff }) {
            let width = date.frame.minX - 112
            if width > 12 {
                canvas.fill(CGRect(x: 88, y: date.frame.midY, width: width, height: 2))
                canvas.fill(CGRect(x: 992 - width, y: date.frame.midY, width: width, height: 2))
            }
        }
        if !layout.placements.contains(where: { $0.role == .caption(0) }) {
            let center = layout.geometry.safeArea.maxY - (layout.placements.contains { $0.role == .cutoff } ? 118 : 178)
            for x: CGFloat in [424, 540, 656] { star(x, center, x == 540 ? 67 : 28, canvas) }
            for y: CGFloat in [center - 7, center + 7] {
                canvas.fill(CGRect(x: 126, y: y, width: 217, height: 3))
                canvas.fill(CGRect(x: 737, y: y, width: 217, height: 3))
            }
        }
        canvas.setAlpha(0.38)
        for rect in layout.rules { canvas.fill(rect) }
        canvas.setAlpha(1)
        if layout.geometry == .story {
            YearInReviewTicketFrieze.leader(layout.stage, ink: ink, in: canvas)
            return
        }
        canvas.setFillColor(ink.paper)
        perforate(at: layout.geometry.bounds.maxY - 64, in: canvas)
    }

    static func perforate(at y: CGFloat, in canvas: CGContext) {
        for hole in 0..<24 {
            let rect = CGRect(x: 68 + CGFloat(hole) * 40, y: y, width: 24, height: 15)
            canvas.addPath(CGPath(roundedRect: rect, cornerWidth: 4, cornerHeight: 4, transform: nil))
        }
        canvas.fillPath()
    }

    static func star(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ canvas: CGContext) {
        canvas.move(to: CGPoint(x: x, y: y - radius))
        for index in 1..<8 {
            let angle = CGFloat(index) * .pi / 4
            let length = index.isMultiple(of: 2) ? radius : radius / 3
            canvas.addLine(to: CGPoint(x: x + sin(angle) * length, y: y - cos(angle) * length))
        }
        canvas.closePath()
        canvas.fillPath()
    }
}
