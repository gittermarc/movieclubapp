import CoreGraphics
import Foundation

/// Measured cells on the light ticket stub. Reading order is row-major.
nonisolated struct YearInReviewTicketDetails {
    typealias Placement = YearInReviewTicketLayout.Placement
    private typealias Cell = YearInReviewTicketCell

    let placements: [Placement]
    let rules: [CGRect]

    static func arrange(_ content: YearInReviewCardContent, stage: YearInReviewTicketStage,
                        top: CGFloat) throws -> Self? {
        let facts = content.highlights
        guard !facts.isEmpty else { return Self(placements: [], rules: []) }
        let personal = content.perspective == .personal
        let capacity = stage.geometry.safeArea.maxY - top
        // At the smallest setting even two very long neighbours can reflow
        // into full-width rows. No fact changes place in the reading copy.
        let twoAcross = facts.count >= 2 && stage.size > 32
        var rows: [[Cell]] = []
        for (index, fact) in facts.enumerated() {
            try Task.checkCancellation()
            let paired = index < 2 && twoAcross
            let field = YearInReviewCardText.field(fact, personal: personal)
            let lastInline = index == 2 && (stage.geometry == .card || stage.size < 40)
            guard let cell = try Cell.make(field, fact: fact, size: stage.size, paired: paired,
                                           compact: lastInline || stage.size == 32)
            else { return nil }
            if paired && index == 1 { rows[0].append(cell) } else { rows.append([cell]) }
        }

        let heights = rows.map { $0.map(\.height).max() ?? 0 }
        let remainder = capacity - heights.reduce(0, +)
        let gaps = max(0, rows.count - 1)
        guard remainder >= CGFloat(gaps) * 16 else { return nil }
        let margin = (remainder - CGFloat(gaps) * 16) / CGFloat(rows.count + 1)
        var y = top + margin
        var placements: [Placement] = []
        var rules: [CGRect] = []
        var index = 0
        for (rowNumber, row) in rows.enumerated() {
            let height = heights[rowNumber]
            if rowNumber > 0 {
                let separator = y - 8 - margin / 2
                rules.append(CGRect(x: 96, y: separator - 1, width: 888, height: 2))
            }
            if row.count == 2 {
                rules.append(CGRect(x: 539, y: y + 5, width: 2, height: height - 10))
            }
            for (column, cell) in row.enumerated() {
                let x: CGFloat = row.count == 1 ? 540 : (column == 0 ? 307 : 773)
                placements += cell.lines(index: index, center: CGPoint(x: x, y: y + height / 2))
                index += 1
            }
            y += height + 16 + margin
        }
        return Self(placements: placements, rules: rules)
    }
}
