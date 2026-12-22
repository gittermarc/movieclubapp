import CoreGraphics
import Foundation

nonisolated struct YearInReviewTicketLayout {
    nonisolated enum Role: Equatable {
        case brand, heading, cutoff, filmLabel, filmCount
        case caption(Int), value(Int)
    }

    nonisolated struct Placement {
        let role: Role
        let type: YearInReviewTicketLine
        let frame: CGRect

        init(_ role: Role, _ type: YearInReviewTicketLine, center: CGFloat, x: CGFloat = 540) {
            self.role = role
            self.type = type
            let size = type.bounds.size
            frame = CGRect(x: x - size.width / 2, y: center - size.height / 2,
                           width: size.width, height: size.height)
        }

        // Translate the measured baseline from Core Text's upward y-axis.
        func origin(in geometry: YearInReviewCardGeometry) -> CGPoint {
            CGPoint(x: frame.minX - type.bounds.minX, y: geometry.bounds.maxY - frame.minY - type.bounds.maxY)
        }
    }

    let personal: Bool
    let placements: [Placement]
    let stage: YearInReviewTicketStage
    let rules: [CGRect]
    var geometry: YearInReviewCardGeometry { stage.geometry }
    var tear: CGFloat { stage.tear }

    private typealias Copy = YearInReviewCardText
    private typealias TypeSetter = YearInReviewTicketType

    static func make(for content: YearInReviewCardContent, hasCover: Bool = false,
                     geometry: YearInReviewCardGeometry = .card) throws -> Self {
        try Task.checkCancellation()
        let personal = content.perspective == .personal
        let title = content.highlights.contains { value in
            if case .title = value { return true }
            return false
        }
        guard !hasCover || title, content.highlights.count <= 3 else { throw YearInReviewPreviewError.unavailable }
        let date = try Copy.cutoff(for: content).map { try TypeSetter.single($0, size: 38, font: TypeSetter.mono) }
        let color = YearInReviewTicketInk(personal: personal).accent
        let brand = try TypeSetter.single(Copy.brand, size: 40, width: 446, tracking: 5, height: 44)
        let empty = content.highlights.isEmpty
        // Compact settings reclaim vertical room above the stub, without
        // scaling a whole finished card or pushing type below the minimum.
        for stage in YearInReviewTicketStage.variants(hasCover: hasCover, geometry: geometry) {
            try Task.checkCancellation()
            let dateY = stage.tear + (empty ? 88 : 51)
            let top = date.map { dateY + $0.bounds.height / 2 + 12 } ?? (stage.tear + 26)
            let details: YearInReviewTicketDetails
            do {
                guard let arranged = try YearInReviewTicketDetails.arrange(content, stage: stage, top: top)
                else { continue }
                details = arranged
            } catch YearInReviewPreviewError.unavailable {
                // A fixed label may still fit the wider single-column variant.
                continue
            }
            let titleTop = stage.brandY + 24
            let heading = try TypeSetter.heading(Copy.heading(for: content), year: content.year,
                                                  height: stage.panel.minY - titleTop - 27, accent: color)
            var lines = [Placement(.brand, brand, center: stage.brandY),
                         Placement(.heading, heading, center: (titleTop + stage.panel.minY) / 2)]
            if let date { lines.append(Placement(.cutoff, date, center: dateY)) }
            // Placement order follows the reading copy, not geometric scan lines.
            let count = try stage.count(Copy.count(for: content), empty: empty)
            lines += count
            lines += details.placements
            let result = Self(personal: personal, placements: lines, stage: stage, rules: details.rules)
            if result.fits { return result }
        }
        if title { throw YearInReviewPreviewError.titleTooLong }
        throw YearInReviewPreviewError.unavailable
    }

    private var fits: Bool {
        if let frame = stage.coverBounds {
            guard geometry == .card || geometry.safeArea.contains(frame), stage.panel.contains(frame),
                  !frame.intersects(stage.clearArea) else { return false }
        }
        for (index, item) in placements.enumerated() {
            let frame = item.frame
            let box = frame.insetBy(dx: -1, dy: -1)
            guard geometry.safeArea.contains(frame),
                  !placements.prefix(index).contains(where: { box.intersects($0.frame) }),
                  !rules.contains(where: { box.intersects($0) }),
                  stage.coverBounds?.intersects(box) != true else { return false }
            switch item.role {
            case .brand, .heading:
                guard frame.maxY < stage.panel.minY else { return false }
            case .cutoff, .caption, .value:
                guard frame.minY > tear + 10 else { return false }
            case .filmCount, .filmLabel:
                guard stage.clearArea.contains(frame) else { return false }
            }
        }
        return true
    }
}
