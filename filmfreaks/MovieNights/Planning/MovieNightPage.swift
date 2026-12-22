internal import SwiftUI

extension View {
    func movieNightPage(_ display: DisplaySettings) -> some View {
        modifier(MovieNightObservedPage(display: display, list: false))
    }

    func movieNightList(_ display: DisplaySettings) -> some View {
        modifier(MovieNightObservedPage(display: display, list: true))
    }

    func movieNightPage() -> some View { modifier(MovieNightPage(local: nil, list: false)) }
    func movieNightList() -> some View { modifier(MovieNightPage(local: nil, list: true)) }
    func movieNightRow() -> some View { modifier(MovieNightRow()) }
}

/// Supply standalone sheets with the existing object. A local sheet never
/// requests a scheme, changes the host identity or mounts a second app root.
private struct MovieNightObservedPage: ViewModifier {
    @ObservedObject var display: DisplaySettings
    let list: Bool
    @Environment(\.colorScheme) private var scheme
    var reader = AppearancePaletteReader()

    func body(content: Content) -> some View {
        let appearance = MovieClubAppearance(settings: display, scheme: scheme, source: reader.source(for: display),
                                             palette: reader.palette(for: display))
        content.modifier(MovieNightPage(local: appearance, list: list))
    }
}

private struct MovieNightPage: ViewModifier {
    let local: MovieClubAppearance?
    let list: Bool
    @Environment(\.movieClubAppearance) private var inherited
    @Environment(\.colorScheme) private var scheme
    var reader = AppearancePaletteReader()

    func body(content: Content) -> some View {
        let resolved = local?.palette ?? reader.current
        let surface = resolved?.shellSurface
        content
            .environment(\.movieClubAppearance, local ?? inherited)
            .foregroundStyle(surface.map { AnyShapeStyle($0.text) } ?? AnyShapeStyle(.foreground))
            .tint(resolved?.accent ?? .accentColor)
            .scrollContentBackground(list && surface != nil ? .hidden : .automatic)
            .background {
                if let surface {
                    surface.canvas.ignoresSafeArea()
                        .toolbarBackground(surface.header, for: .navigationBar)
                        .toolbarBackground(.visible, for: .navigationBar)
                        .toolbarColorScheme(scheme, for: .navigationBar)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                } else if !list {
                    Color(.systemGroupedBackground)
                }
            }
    }
}

private struct MovieNightRow: ViewModifier {
    @MovieNightTheme private var theme

    func body(content: Content) -> some View {
        content
            .listRowBackground(theme.palette?.card)
            .listRowSeparatorTint(theme.palette?.separator)
            .listSectionSeparatorTint(theme.palette?.separator)
    }
}
