internal import SwiftUI

/// The two hosts own their presentation and loading. This boundary supplies
/// only the palette, including to child sheets with a different local scheme.
struct MovieDetailAppearance: ViewModifier {
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.movieClubAppearance) private var inherited
    @Environment(\.colorScheme) private var scheme
    private var reader = AppearancePaletteReader()

    func body(content: Content) -> some View {
        let shared = inherited?.settings === display ? reader.current : nil
        let palette = shared ?? reader.palette(for: display)
        let appearance = MovieClubAppearance(settings: display, scheme: scheme,
            source: reader.source(for: display), palette: palette)
        content
            .environment(\.movieClubAppearance, appearance)
            .tint(palette.accent)
            .fontDesign(display.preferredFontDesign)
    }
}

@propertyWrapper
@MainActor
struct MovieDetailTheme: DynamicProperty {
    private var reader = AppearancePaletteReader()
    @Environment(\.movieClubAppearance) private var host
    init() {}

    var wrappedValue: MovieDetailColors {
        MovieDetailColors(palette: reader.current?.shellSurface, plain: host?.settings.cardStyle == .plain)
    }
}

struct MovieDetailColors {
    let palette: AppearancePalette?
    let plain: Bool

    var text: Color { palette?.text ?? .primary }
    var metadata: Color { palette?.metadata ?? .secondary }
    var action: AnyShapeStyle {
        palette.map { AnyShapeStyle($0.accent) } ?? AnyShapeStyle(.foreground)
    }
    var listRow: Color? { plain ? palette?.canvas : palette?.card }
    var heroTitle: Color { palette?.text ?? .white }
    var heroNote: Color { palette?.metadata ?? .white }
    var heroPlate: Color { palette?.header ?? .clear }
    var heroRating: Color { palette?.accent ?? .white }

    func surface(inset: Bool, standard: Color) -> Color {
        guard let palette else { return standard }
        if inset { return plain ? palette.card : palette.inset }
        return plain ? .clear : palette.card
    }

    /// Themed text has its own opaque backing. System white text keeps
    /// a neutral scrim, including against a solid white background.
    func scrim(opaque: Bool, high: Bool) -> Color {
        if palette != nil { return .clear }
        return .black.opacity(opaque ? 1 : (high ? 0.91 : 0.84))
    }
}
