import CoreGraphics
import Foundation

/// Reflow the entire lower stub. There are no reserved slots for unselected facts.
nonisolated struct YearInReviewTicketDetails {
    typealias Placement = YearInReviewTicketLayout.Placement
    private typealias TypeSetter = YearInReviewTicketType
    private typealias Line = YearInReviewTicketLine

    let placements: [Placement]
    let rules: [CGFloat]

    private nonisolated struct Block {
        let caption: Line
        let value: [Line]

        var height: CGFloat {
            caption.bounds.height + 8 + value.reduce(CGFloat.zero) { $0 + $1.bounds.height + 3 } - 3
        }
    }

    static func arrange(_ fields: [YearInReviewCardText.Field], size: CGFloat,
                        top: CGFloat) throws -> Self? {
        guard !fields.isEmpty else { return Self(placements: [], rules: []) }
        var blocks: [Block] = []
        let bottom: CGFloat = 1238
        let capacity = bottom - top
        for field in fields {
            let caption = try TypeSetter.single(field.caption, size: size >= 44 ? 36 : 32)
            guard let value = try TypeSetter.wrap(field.value, size: size, limit: 12) else { return nil }
            blocks.append(Block(caption: caption, value: value))
        }
        let height = blocks.reduce(CGFloat.zero) { $0 + $1.height }
        let gap = (capacity - height) / CGFloat(blocks.count + 1)
        guard gap >= 20 else { return nil }
        var y = top + gap
        var placements: [Placement] = []
        var rules: [CGFloat] = []
        for (index, block) in blocks.enumerated() {
            if index > 0 { rules.append(y - gap / 2) }
            let label = block.caption
            placements.append(Placement(.caption(index), label, center: y + label.bounds.height / 2))
            y += label.bounds.height + 8
            for line in block.value {
                placements.append(Placement(.value(index), line, center: y + line.bounds.height / 2))
                y += line.bounds.height + 3
            }
            y += gap - 3
        }
        return Self(placements: placements, rules: rules)
    }
}
