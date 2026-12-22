import CoreGraphics

nonisolated struct YearInReviewTicketInk {
    let paper = CGColor(srgbRed: 16 / 255, green: 29 / 255, blue: 49 / 255, alpha: 1)
    let screen = CGColor(srgbRed: 10 / 255, green: 20 / 255, blue: 32 / 255, alpha: 1)
    let cream = CGColor(srgbRed: 1, green: 241 / 255, blue: 210 / 255, alpha: 1)
    let accent: CGColor
    let deep: CGColor
    let glow: CGColor

    init(personal: Bool) {
        accent = personal
            ? CGColor(srgbRed: 129 / 255, green: 229 / 255, blue: 214 / 255, alpha: 1)
            : CGColor(srgbRed: 1, green: 178 / 255, blue: 103 / 255, alpha: 1)
        deep = personal
            ? CGColor(srgbRed: 10 / 255, green: 67 / 255, blue: 70 / 255, alpha: 1)
            : CGColor(srgbRed: 117 / 255, green: 48 / 255, blue: 23 / 255, alpha: 1)
        glow = personal
            ? CGColor(srgbRed: 8 / 255, green: 55 / 255, blue: 63 / 255, alpha: 1)
            : CGColor(srgbRed: 60 / 255, green: 42 / 255, blue: 45 / 255, alpha: 1)
    }

    func color(for role: YearInReviewTicketLayout.Role, cinema: Bool) -> CGColor {
        switch role {
        case .brand: accent
        case .heading: cream
        case .cutoff, .value: paper
        case .caption: deep
        case .filmCount: cinema ? screen : accent
        case .filmLabel: cinema ? screen : cream
        }
    }
}
