import CoreGraphics
import Foundation

/// All coordinates are measured from the top. The auditorium keeps its
/// native 2:1 proportions. Compact variants only crop the last seat rows.
nonisolated struct YearInReviewTicketStage {
    let tear: CGFloat
    let panel: CGRect
    let cover: CGRect?
    let size: CGFloat
    static let tilt: CGFloat = .pi / 44

    static func variants(hasCover: Bool) -> [Self] {
        let variants: [(CGFloat, CGFloat, CGFloat)] = [
            (300, 872, 40), (286, 844, 38), (264, 786, 36), (246, 738, 34), (234, 706, 32)
        ]
        return variants.map { top, tear, size in
            let height = min(540, tear - top - 18)
            let panel = CGRect(x: 0, y: top, width: 1080, height: height)
            let width = (height - 46) / 1.5
            let frame = CGRect(x: 816 - width / 2, y: top + 23, width: width, height: height - 46)
            return Self(tear: tear, panel: panel, cover: hasCover ? frame : nil, size: size)
        }
    }

    var coverBounds: CGRect? {
        guard let cover else { return nil }
        return CGRect(x: -cover.width / 2, y: -cover.height / 2, width: cover.width, height: cover.height)
            .applying(CGAffineTransform(rotationAngle: Self.tilt))
            .offsetBy(dx: cover.midX, dy: cover.midY)
    }

    var clearArea: CGRect {
        if cover == nil {
            // Centre of the cinema screen, above the skyline and between the stars.
            return CGRect(x: 276, y: panel.minY + 16, width: 528, height: 314)
        }
        return CGRect(x: 88, y: panel.minY + 12, width: 498, height: panel.height - 24)
    }

    func count(_ field: YearInReviewCardText.Field, empty: Bool) throws -> [YearInReviewTicketLayout.Placement] {
        typealias Face = YearInReviewTicketType
        let cinema = cover == nil
        let width = clearArea.width - 4
        let label = try Face.single(field.caption, size: cinema ? 46 : 42, width: width, height: 56)
        let maxHeight: CGFloat = cinema ? 236 : panel.height * 0.60
        let number = try Face.single(field.value, size: cinema ? (empty ? 320 : 298) : 410,
                                     width: width, font: Face.display, height: maxHeight)
        let center = panel.minY + (cinema ? 136 : panel.height * 0.412)
        let foot = panel.minY + (cinema ? 296 : panel.height * 0.835)
        return [.init(.filmLabel, label, center: foot, x: clearArea.midX),
                .init(.filmCount, number, center: center, x: clearArea.midX)]
    }
}
