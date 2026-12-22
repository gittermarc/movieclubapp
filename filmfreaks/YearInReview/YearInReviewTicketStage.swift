import CoreGraphics
import Foundation

/// All coordinates are measured from the top. Only the original theatre
/// illustration is framed closer in the story. Its ratio stays at 2:1.
nonisolated struct YearInReviewTicketStage {
    let geometry: YearInReviewCardGeometry
    let tear: CGFloat
    let panel: CGRect
    let cover: CGRect?
    let size: CGFloat
    static let tilt: CGFloat = .pi / 44

    static func variants(hasCover: Bool, geometry: YearInReviewCardGeometry) -> [Self] {
        let variants: [(CGFloat, CGFloat, CGFloat)]
        let depth: CGFloat
        let posterCenter: CGFloat
        switch geometry {
        case .card:
            variants = [(300, 872, 40), (286, 844, 38), (264, 786, 36), (246, 738, 34), (234, 706, 32)]
            depth = 540
            posterCenter = 816
        case .story:
            variants = [(502, 1182, 40), (484, 1144, 38), (462, 1088, 36), (440, 1020, 34), (414, 940, 32)]
            depth = hasCover ? 660 : 612
            posterCenter = 764
        }
        return variants.map { top, tear, size in
            let height = min(depth, tear - top - 18)
            let panel = CGRect(x: 0, y: top, width: geometry.bounds.width, height: height)
            let width = (height - 46) / 1.5
            let frame = CGRect(x: posterCenter - width / 2, y: top + 23, width: width, height: height - 46)
            return Self(geometry: geometry, tear: tear, panel: panel, cover: hasCover ? frame : nil, size: size)
        }
    }

    var brandY: CGFloat { geometry.safeArea.minY + 24 }

    var auditorium: CGRect {
        let width: CGFloat = geometry == .story ? 1224 : geometry.bounds.width
        return CGRect(x: panel.midX - width / 2, y: panel.minY, width: width, height: width / 2)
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
            let factor = auditorium.width / panel.width
            return CGRect(x: panel.midX - 264 * factor, y: panel.minY + 16 * factor,
                          width: 528 * factor, height: 314 * factor)
        }
        return CGRect(x: 88, y: panel.minY + 12, width: geometry == .story ? 432 : 498,
                      height: panel.height - 24)
    }

    var labelY: CGFloat {
        panel.minY + (cover == nil ? 296 * auditorium.width / panel.width : panel.height * 0.835)
    }

    func count(_ field: YearInReviewCardText.Field, empty: Bool) throws -> [YearInReviewTicketLayout.Placement] {
        typealias Face = YearInReviewTicketType
        let cinema = cover == nil
        let width = clearArea.width - 4
        let factor = auditorium.width / panel.width
        let label = try Face.single(field.caption, size: cinema ? 46 * factor : 42, width: width, height: 56)
        let maxHeight: CGFloat = cinema ? 236 * factor : panel.height * 0.60
        let coverSize: CGFloat = geometry == .story ? 540 : 410
        let screenSize: CGFloat = empty ? 320 : 298
        let size = cinema ? screenSize * factor : coverSize
        let number = try Face.single(field.value, size: size, width: width, font: Face.display, height: maxHeight)
        let center = panel.minY + (cinema ? 136 * factor : panel.height * 0.412)
        return [.init(.filmLabel, label, center: labelY, x: clearArea.midX),
                .init(.filmCount, number, center: center, x: clearArea.midX)]
    }
}
