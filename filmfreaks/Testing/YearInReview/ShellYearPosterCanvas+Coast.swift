#if DEBUG && targetEnvironment(simulator)
import CoreGraphics

nonisolated extension ShellYearPosterCanvas {
    func light() {
        sun(96, 330, 85, 0xFFF3AA)
        rect(0, 100, 300, 103, 0x187F98)
        for i in 0..<6 {
            rect(40 + CGFloat(i % 3) * 13, 135 + CGFloat(i) * 12, 72, 4, 0xF5D888)
        }
        shape(0xFFFAC9, [(204, 330), (0, 278), (0, 307)])
        shape(ink, [(60, 99), (127, 163), (152, 187), (235, 219), (300, 185), (300, 80)])
        shape(0xFFF9DC, [(163, 187), (181, 315), (226, 315), (245, 187)])
        shape(0xDA4637, [(169, 226), (174, 266), (234, 266), (240, 226)])
        rect(171, 308, 65, 12, ink)
        rect(180, 319, 46, 28, 0xFFA72D)
        rect(185, 322, 36, 21, 0xFFFEDD)
        shape(ink, [(166, 346), (204, 374), (241, 346)])
        rect(201, 368, 5, 23, ink)
    }

    func coast(_ motif: ShellYearPoster) {
        switch motif {
        case .ice:
            sun(87, 332, 61, 0xB6F9FF)
            shape(0xDCFDF5, [(0, 221), (73, 286), (100, 251), (184, 398), (300, 232), (300, 98), (0, 98)])
            shape(0x4794C6, [(115, 190), (187, 312), (184, 398), (300, 232), (300, 140)])
            shape(ink, [(0, 205), (69, 179), (151, 196), (230, 160), (300, 214), (300, 80), (0, 80)])
            shape(0xB4EDEC, [(106, 170), (168, 179), (173, 131)])
        case .sand:
            sun(181, 333, 64, 0xFFF4AC)
            shape(0xCC733D, [(0, 245), (125, 329), (300, 148), (300, 80), (0, 80)])
            shape(0xF4C56F, [(0, 245), (125, 329), (87, 187), (0, 150)])
            shape(ink, [(0, 114), (217, 240), (300, 160), (300, 80), (0, 80)])
        case .shore:
            sun(205, 295, 74, 0xFDE4BC)
            rect(0, 80, 300, 145, ink)
            for i in 0..<5 {
                rect(150 + CGFloat(i % 2) * 25, 207 - 16 * CGFloat(i), 83, 4, 0xD69590)
            }
            shape(0xFFF4D7, [(35, 223), (124, 384), (124, 223)])
            shape(0xF89B56, [(131, 223), (131, 348), (168, 223)])
            shape(0xBB6C69, [(17, 214), (184, 214), (154, 189), (45, 189)])
        case .dike:
            sun(70, 258, 104, 0xFFE9A8)
            shape(ink, [(0, 114), (300, 238), (300, 80), (0, 80)])
            for index in 0..<12 {
                let x = 25 * CGFloat(index)
                rect(x, 115 + x * 0.41, 8, 41, ink)
            }
            shape(ink, [(0, 135), (300, 258), (300, 266), (0, 143)])
        default:
            break
        }
    }
}
#endif
