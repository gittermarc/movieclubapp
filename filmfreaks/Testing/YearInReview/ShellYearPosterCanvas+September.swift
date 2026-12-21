#if DEBUG && targetEnvironment(simulator)
import CoreGraphics
import Foundation

nonisolated extension ShellYearPosterCanvas {
    func bridge() {
        sun(180, 277, 78, 0xD4FFEA)
        rect(0, 94, 300, 77, 0x246676)
        for x: CGFloat in [42, 221] {
            rect(x, 135, 14, 240, ink)
            rect(x + 24, 135, 14, 240, ink)
            for y: CGFloat in [305, 351] { rect(x, y, 37, 12, ink) }
            sun(x + 7, 379, 4, 0xFFD087)
            sun(x + 31, 379, 4, 0xFFD087)
        }
        for i in 0..<51 {
            let x = CGFloat(i) * 6
            let distance = (x - 150) / 95
            let y = 238 + 119 * distance * distance
            let top = x < 55 || x > 245 ? 370 - (abs(150 - x) - 95) * 1.65 : y
            rect(x, 194, 2, top - 194, ink)
            sun(x, top, 6, ink)
        }
        rect(0, 183, 300, 15, ink)
        for i in 0..<12 { sun(CGFloat(i) * 27, 204, 3.5, 0xFFE590) }
        shape(ink, [(0, 100), (0, 154), (95, 115), (212, 131), (300, 163), (300, 100)])
    }

    func harbor() {
        sun(200, 300, 89, 0xFFBD55)
        rect(0, 97, 300, 65, ink)
        for x: CGFloat in [14, 102] {
            let y: CGFloat = x == 14 ? 364 : 292
            shape(ink, [(x, 150), (x + 20, y), (x + 30, y), (x + 12, 150)])
            shape(ink, [(x, y - 25), (x + 126, y - 68), (x + 126, y - 77), (x, y - 42)])
            rect(x + 103, y - 102, 3, 43, ink)
            rect(x + 91, y - 117, 28, 17, ink)
            sun(x + 24, y, 4, 0xFFEB98)
        }
        shape(ink, [(124, 166), (300, 185), (270, 144), (156, 144)])
        rect(228, 171, 45, 28, ink)
        rect(241, 195, 4, 45, ink)
        for x: CGFloat in [235, 248, 261] { rect(x, 183, 6, 6, 0xFFD89A) }
        for i in 0..<5 { rect(165 + CGFloat(i % 2) * 20, 118 + CGFloat(i) * 8, 77, 3, 0xF84C36) }
    }

    func tide() {
        sun(202, 322, 60, 0xFFF4AE)
        let palette = [0xFFF2C4, 0x29B6BE, 0x117F98, 0x52C4BD, 0x0B697E, ink]
        for band in 0..<6 {
            let top = 197 - CGFloat(band) * 17
            let crest = 388 - CGFloat(band) * 31
            canvas.setFillColor(color(palette[band]))
            canvas.move(to: CGPoint(x: 0, y: top))
            canvas.addCurve(to: CGPoint(x: 148, y: crest), control1: CGPoint(x: 118, y: top + 6),
                            control2: CGPoint(x: 27, y: crest + 28))
            canvas.addCurve(to: CGPoint(x: 300, y: top + 29), control1: CGPoint(x: 33, y: crest - 44),
                            control2: CGPoint(x: 209, y: top - 62))
            canvas.addLine(to: CGPoint(x: 300, y: 80))
            canvas.addLine(to: CGPoint(x: 0, y: 80))
            canvas.closePath()
            canvas.fillPath()
        }
        for index in 0..<14 {
            sun(109 + CGFloat(index * 17 % 90), 382 + CGFloat(index * 13 % 40),
                1 + CGFloat(index % 4), 0xFFF5CE)
        }
    }

    func mist() {
        sun(167, 274, 85, 0xFFA3C1)
        for i in 0..<6 {
            let x = CGFloat(i) * 16
            let top = 455 - x * 1.9
            for origin in [x, 300 - x] {
                let delta: CGFloat = origin < 150 ? 1 : -1
                let crown = origin + delta * 23
                shape(ink, [(origin, 162), (crown, top), (origin + 13, 162)])
                shape(ink, [(origin, 208), (crown, top), (origin + delta * 54, 208)])
            }
        }
        rect(0, 90, 300, 95, ink)
        shape(ink, [(62, 169), (76, 222), (99, 254), (203, 254), (226, 222), (239, 169)])
        shape(0x853261, [(97, 221), (109, 245), (192, 245), (207, 221)])
        for x: CGFloat in [96, 204] {
            shape(0xFF714B, [(x, 195), (x - 46, 111), (x + 40, 111)])
            rect(x - 15, 188, 30, 12, 0xFFFCC5)
        }
    }
}
#endif
