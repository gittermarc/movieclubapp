import CoreGraphics
import Foundation

nonisolated struct YearInReviewTicketCell {
    private typealias Face = YearInReviewTicketType
    private typealias Line = YearInReviewTicketLine
    private let caption: Line
    private let values: [Line]
    private let inline: Bool

    static func make(_ field: YearInReviewCardText.Field, fact: YearInReviewCardHighlight, size: CGFloat,
                     paired: Bool, compact: Bool) throws -> Self? {
        let width: CGFloat = paired ? 434 : Face.available
        let caption = try Face.single(field.caption, size: size, width: width)
        let value = field.value
        guard value.utf16.prefix(4097).count <= 4096 else { return nil }

        if compact, case .title = fact {
            let space = width - caption.bounds.width - 36
            let titleSize = size > 36 ? size + 22 : size
            if let title = try Face.wrap(value, size: titleSize, limit: 1, width: space, font: Face.italic) {
                return Self(caption: caption, values: title, inline: true)
            }
        }

        let text: [Line]
        switch fact {
        case .month, .genre:
            // Split the formatter's own phrase. The leading space belongs
            // to the second run, so joining both always reproduces CardText.
            let marker: String
            if case .month = fact { marker = " mit " } else { marker = " bei " }
            guard let split = value.range(of: marker, options: .backwards)?.lowerBound else { return nil }
            let name = String(value[..<split])
            let basis = String(value.suffix(from: split))
            let heading = try Face.single(name, size: size == 32 ? 48 : (size - 30) * 4 + 56,
                                          width: width, font: Face.display)
            let detail = try Face.single(basis, size: size, width: width, font: Face.body)
            text = [heading, detail]
        case .average, .title:
            let pointSize: CGFloat
            let font: String
            if case .title = fact, size > 34 {
                pointSize = size + 12
                font = Face.italic
            } else {
                pointSize = max(32, size - 4)
                font = Face.bold
            }
            guard let wrapped = try Face.wrap(value, size: pointSize, limit: 12, width: width, font: font)
            else { return nil }
            text = wrapped
        }
        return Self(caption: caption, values: text, inline: false)
    }

    var height: CGFloat {
        if inline { return max(caption.bounds.height, values[0].bounds.height) }
        return caption.bounds.height + 8 + values.reduce(CGFloat.zero) { $0 + $1.bounds.height + 4 } - 4
    }

    func lines(index: Int, center: CGPoint) -> [YearInReviewTicketLayout.Placement] {
        if inline {
            let start = center.x - (caption.bounds.width + 36 + values[0].bounds.width) / 2
            let x = start + caption.bounds.width / 2
            let right = start + caption.bounds.width + 36 + values[0].bounds.width / 2
            return [.init(.caption(index), caption, center: center.y, x: x),
                    .init(.value(index), values[0], center: center.y, x: right)]
        }
        var y = center.y - height / 2
        let labelY = y + caption.bounds.height / 2
        var result = [YearInReviewTicketLayout.Placement(.caption(index), caption, center: labelY, x: center.x)]
        y += caption.bounds.height + 8
        for line in values {
            result.append(.init(.value(index), line, center: y + line.bounds.height / 2, x: center.x))
            y += line.bounds.height + 4
        }
        return result
    }
}
