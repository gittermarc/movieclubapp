internal import SwiftUI

extension AppearancePalette {
    /// A manual accent alone does not replace the system's materials.
    var shellSurface: AppearancePalette? {
        style == .standard ? nil : self
    }
}

/// Only the preference provider changes. The native tab, navigation and split
/// hosts (and every task inside them) retain their original identities.
struct AppShellBarBackground: View {
    enum Bar { case navigation, tabs }
    let bar: Bar
    @Environment(\.appShellContextAction) private var action
    @Environment(\.colorScheme) private var scheme
    var reader = AppearancePaletteReader()

    var body: some View {
        if action != nil, let palette = reader.current?.shellSurface {
            let placement: ToolbarPlacement = bar == .navigation ? .navigationBar : .tabBar
            Color.clear
                .toolbarBackground(bar == .navigation ? palette.header : palette.card, for: placement)
                .toolbarBackground(.visible, for: placement)
                .toolbarColorScheme(scheme, for: placement)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

extension View {
    func appShellTabBackground() -> some View {
        background { AppShellBarBackground(bar: .tabs) }
    }
}

/// Limit the accent to the visible symbol. The native menu retains its roles.
struct AppShellToolbarIcon: View {
    let name: String
    var reader = AppearancePaletteReader()

    var body: some View {
        let surface = reader.current?.shellSurface
        Image(systemName: name)
            .foregroundStyle(surface.map { AnyShapeStyle($0.accent) } ?? AnyShapeStyle(.foreground))
    }
}
