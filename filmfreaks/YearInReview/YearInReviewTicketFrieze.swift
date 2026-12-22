import CoreGraphics
import Foundation

/// Pure decoration in the story's top and bottom margins. No numbers,
/// labels or artwork to infer from beneath another app's controls.
nonisolated enum YearInReviewTicketFrieze {
    private typealias Drawing = YearInReviewTicketDrawing

    static func crown(_ ink: YearInReviewTicketInk, in canvas: CGContext) {
        canvas.saveGState()
        defer { canvas.restoreGState() }
        canvas.translateBy(x: 540, y: 120)
        canvas.setStrokeColor(ink.accent)
        canvas.setLineWidth(2)
        canvas.setAlpha(0.52)
        for index in 0..<72 {
            let angle = CGFloat(index) * .pi / 36
            let outer: CGFloat = index.isMultiple(of: 3) ? 106 : 84
            let x = cos(angle)
            let y = sin(angle)
            canvas.move(to: CGPoint(x: 71 * x, y: 71 * y))
            canvas.addLine(to: CGPoint(x: outer * x, y: outer * y))
        }
        canvas.strokePath()
        canvas.setFillColor(ink.accent)
        for direction: CGFloat in [-1, 1] {
            canvas.saveGState()
            canvas.scaleBy(x: direction, y: 1)
            canvas.fill(CGRect(x: 204, y: -1, width: 336, height: 2))
            for step in 1..<3 {
                let i = CGFloat(step)
                canvas.fill(CGRect(x: 204 + i * 36, y: -1 - 15 * i, width: 336 - 36 * i, height: 2))
                canvas.fill(CGRect(x: 204 + i * 36, y: -1 + 15 * i, width: 336 - 36 * i, height: 2))
            }
            Drawing.star(155, 0, 23, canvas)
            canvas.restoreGState()
        }
        canvas.setAlpha(1)
        canvas.strokeEllipse(in: CGRect(x: -61, y: -61, width: 122, height: 122))
        canvas.fillEllipse(in: CGRect(x: -54, y: -54, width: 108, height: 108))
        canvas.setFillColor(ink.paper)
        for index in 0..<5 {
            let angle = CGFloat(index) * 2 * CGFloat.pi / 5
            canvas.fillEllipse(in: CGRect(x: 33 * sin(angle) - 13, y: -33 * cos(angle) - 13,
                                          width: 26, height: 26))
        }
        Drawing.star(0, 0, 14, canvas)
    }

    static func leader(_ stage: YearInReviewTicketStage, ink: YearInReviewTicketInk, in canvas: CGContext) {
        let bounds = stage.geometry.bounds
        let foot = bounds.maxY - 188
        canvas.setFillColor(ink.paper)
        canvas.fill(CGRect(x: 0, y: foot, width: bounds.width, height: 188))
        canvas.setFillColor(ink.deep)
        canvas.fill(CGRect(x: 0, y: foot - 14, width: bounds.width, height: 4))
        canvas.setFillColor(ink.accent)
        Drawing.perforate(at: foot + 21, in: canvas)
        Drawing.perforate(at: bounds.maxY - 36, in: canvas)
        for x in stride(from: 60, through: 1020, by: 160) {
            let window = CGRect(x: CGFloat(x) - 73, y: foot + 48, width: 146, height: 92)
            canvas.setFillColor(ink.glow)
            canvas.fill(window)
            canvas.setFillColor(ink.accent)
            Drawing.star(window.midX, window.midY, x == 540 ? 33 : 12, canvas)
        }
        let gap = stage.tear - stage.panel.maxY
        if gap >= 40 {
            canvas.setFillColor(ink.accent)
            for x in stride(from: 36, through: 1044, by: 36) {
                canvas.fillEllipse(in: CGRect(x: CGFloat(x) - 4, y: stage.panel.maxY + gap / 2 - 4,
                                              width: 8, height: 8))
            }
        }
    }
}
