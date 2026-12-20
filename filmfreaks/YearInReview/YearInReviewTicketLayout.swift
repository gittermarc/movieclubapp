import CoreGraphics
import Foundation

nonisolated struct YearInReviewTicketLayout {
    static let width = 1080
    static let height = 1350
    static let safeArea = CGRect(x: 86, y: 66, width: 908, height: 1172)

    nonisolated enum Role: Equatable {
        case brand, heading, cutoff, filmLabel, filmCount
        case caption(Int), value(Int)
    }

    nonisolated struct Placement {
        let role: Role
        let type: YearInReviewTicketLine
        let frame: CGRect

        init(_ role: Role, _ type: YearInReviewTicketLine, center: CGFloat) {
            self.role = role
            self.type = type
            let size = type.bounds.size
            frame = CGRect(x: (1080 - size.width) / 2, y: center - size.height / 2,
                           width: size.width, height: size.height)
        }

        // Translate the measured baseline from Core Text's upward y-axis.
        var origin: CGPoint {
            CGPoint(x: frame.minX - type.bounds.minX, y: 1350 - frame.minY - type.bounds.maxY)
        }
    }

    let personal: Bool
    let placements: [Placement]
    let tear: CGFloat
    let rules: [CGFloat]

    private typealias Copy = YearInReviewCardText
    private typealias TypeSetter = YearInReviewTicketType

    static func make(for content: YearInReviewCardContent) throws -> Self {
        let personal = content.perspective == .personal
        let details = content.highlights.map { Copy.field($0, personal: personal) }
        let count = Copy.count(for: content)
        let date = Copy.cutoff(for: content)
        var header = [
            Placement(.brand, try TypeSetter.single(Copy.brand, size: 46, width: 440), center: 114),
            Placement(.heading, try TypeSetter.single(Copy.heading(for: content), size: 90, font: "Georgia-Bold"),
                      center: date == nil ? 236 : 218)
        ]
        if let date {
            header.append(Placement(.cutoff, try TypeSetter.single(date, size: 36, font: "AvenirNext-Medium"),
                                    center: 307))
        }

        // The large, unadorned ticket gets its own composition. Longer text
        // trades some of the number's size for additional lines below it.
        let variants: [CGFloat] = details.isEmpty ? [50] : [50, 44, 38, 34, 32]
        for size in variants {
            try Task.checkCancellation()
            let capacity = details.isEmpty ? 0 : (size <= 38 ? 3 : details.count)
            let tear: CGFloat = [1090, 896, 790, 710][capacity]
            let numberSize: CGFloat = [468, 382, 308, 256][capacity]
            let labelY: CGFloat = [464, 442, 418, 397][capacity]
            let label = try TypeSetter.single(count.caption, size: capacity == 0 ? 56 : 46)
            let digits = try TypeSetter.single(count.value, size: numberSize, width: 806)
            let center = (labelY + label.bounds.height / 2 + tear) / 2
            let hero = [Placement(.filmLabel, label, center: labelY), Placement(.filmCount, digits, center: center)]
            guard let lower = try YearInReviewTicketDetails.arrange(details, size: size, top: tear) else { continue }
            let lines = header + hero + lower.placements
            guard lines.allSatisfy({ safeArea.contains($0.frame) }),
                  zip(lines, lines.dropFirst()).allSatisfy({ $0.0.frame.maxY + 2 <= $0.1.frame.minY }),
                  hero[1].frame.maxY + 12 < tear else { continue }
            return Self(personal: personal, placements: lines, tear: tear, rules: lower.rules)
        }
        for item in content.highlights {
            if case .title = item { throw YearInReviewPreviewError.titleTooLong }
        }
        throw YearInReviewPreviewError.unavailable
    }
}
