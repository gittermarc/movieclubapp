/// The style is independent of the exact preset match and the requested display mode.
nonisolated enum AppearanceSurfaceStyle: String, CaseIterable, Sendable {
    case standard = "standard"
    case redCarpet = "redCarpet"
    case driveIn = "driveIn"
}

/// Opaque, encoded sRGB triplets. System colors and materials have no fixed substitute.
nonisolated struct AppearanceSwatches: Equatable, Sendable {
    let canvas: UInt32
    let card: UInt32
    let inset: UInt32
    let header: UInt32
    let softAccent: UInt32
    let date: UInt32
    let text: UInt32
    let metadata: UInt32
    let accent: UInt32
    let onAccent: UInt32
    let decorativeLine: UInt32
    let ornament: UInt32

    static func colors(for style: AppearanceSurfaceStyle, dark: Bool) -> Self? {
        switch style {
        case .standard: return nil
        case .redCarpet: return champagne(dark: dark)
        case .driveIn: return cobalt(dark: dark)
        }
    }

    static func champagne(dark: Bool) -> Self { dark ? .redCarpet : .lightBordeaux }
    static func cobalt(dark: Bool) -> Self { dark ? .darkCobalt : .driveIn }

    private static let redCarpet = Self(
        canvas: 0x1B0B14, card: 0x4B1629, inset: 0x351321, header: 0x591125,
        softAccent: 0x63303A, date: 0x63303A, text: 0xFFF2DC, metadata: 0xE4C0BA,
        accent: 0xFFD383, onAccent: 0x1B0B14, decorativeLine: 0x925A46, ornament: 0xFFD383
    )

    private static let driveIn = Self(
        canvas: 0xFFF3D6, card: 0xFFFCF3, inset: 0xF8E9C9, header: 0xFFF3D6,
        softAccent: 0xE2E9FF, date: 0xFFDFB4, text: 0x112456, metadata: 0x485575,
        accent: 0x153FC4, onAccent: 0xFFFFFF, decorativeLine: 0xADBAD9, ornament: 0xC43921
    )

    // These two variants are only used when the effective scheme differs from the design.
    private static let lightBordeaux = Self(
        canvas: 0xFFF4EC, card: 0xFFFCF7, inset: 0xF4DFD7, header: 0xF9E4DF,
        softAccent: 0xF5DCCD, date: 0xF7E5D7, text: 0x391120, metadata: 0x724051,
        accent: 0x861D42, onAccent: 0xFFFFFF, decorativeLine: 0xBF8B74, ornament: 0x95602C
    )

    private static let darkCobalt = Self(
        canvas: 0x091632, card: 0x102450, inset: 0x132B57, header: 0x142F62,
        softAccent: 0x1B3568, date: 0x243864, text: 0xFFF3D6, metadata: 0xC4D5FF,
        accent: 0xA4C1FF, onAccent: 0x091632, decorativeLine: 0x526996, ornament: 0xFF826C
    )
}
