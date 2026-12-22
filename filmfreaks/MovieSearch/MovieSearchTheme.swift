internal import SwiftUI

/// The tab and modal search share this local boundary. A standalone host can
/// inject its existing display object without setting a window preference.
struct MovieSearchAppearance: ViewModifier {
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.movieClubAppearance) private var inherited
    @Environment(\.colorScheme) private var scheme
    var reader = AppearancePaletteReader()

    func body(content: Content) -> some View {
        let current = inherited?.settings === display ? reader.current : nil
        let palette = current ?? reader.palette(for: display)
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
struct MovieSearchTheme: DynamicProperty {
    private var reader = AppearancePaletteReader()
    init() {}

    var wrappedValue: MovieSearchColors {
        MovieSearchColors(palette: reader.current?.shellSurface)
    }
}

struct MovieSearchColors {
    let palette: AppearancePalette?

    var text: Color { palette?.text ?? .primary }
    var metadata: Color { palette?.metadata ?? .secondary }
    var action: AnyShapeStyle {
        palette.map { AnyShapeStyle($0.accent) } ?? AnyShapeStyle(.foreground)
    }
    var skeleton: Color {
        guard let palette else { return Color(.tertiarySystemFill) }
        return palette.accessibility.increasedContrast || palette.accessibility.reduceTransparency
            ? palette.metadata : palette.softAccent
    }

    var usesGradient: Bool {
        guard let palette else { return true }
        return !palette.accessibility.increasedContrast && !palette.accessibility.reduceTransparency
    }

    func surface(_ style: DisplaySettings.CardStyle) -> Color {
        style == .plain ? .clear : (palette?.card ?? Color(.secondarySystemBackground))
    }

    func option(selected: Bool) -> AppearanceColorPair? {
        guard let palette else { return nil }
        return selected ? palette.selection : AppearanceColorPair(fill: palette.card, foreground: palette.text)
    }
}

struct MovieSearchCanvas: View {
    @MovieSearchTheme private var theme
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        Group {
            if let palette = theme.palette {
                if theme.usesGradient {
                    LinearGradient(colors: [palette.header, palette.canvas, palette.canvas],
                                   startPoint: .top, endPoint: .bottom)
                } else {
                    palette.canvas
                }
            } else if accessibility.increasedContrast || accessibility.reduceTransparency {
                Color(.systemBackground)
            } else {
                LinearGradient(colors: [Color(.systemBackground), Color(.secondarySystemBackground)],
                               startPoint: .top, endPoint: .bottom)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
