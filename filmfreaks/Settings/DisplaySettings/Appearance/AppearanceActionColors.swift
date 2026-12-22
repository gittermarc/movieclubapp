internal import SwiftUI

enum AppearanceActionKind {
    case primary
    case secondary
}

extension AppearancePalette {
    /// Roles such as destructive remain system-owned. Keep progress legible
    /// even when the button is disabled for the duration of a save.
    func actionColors(_ kind: AppearanceActionKind, enabled: Bool,
                      role: ButtonRole? = nil) -> AppearanceColorPair? {
        guard role == nil, let primaryAction else { return nil }
        if !enabled {
            return AppearanceColorPair(fill: inset, foreground: style == .standard ? text : metadata)
        }
        switch kind {
        case .primary:
            return primaryAction
        case .secondary:
            return AppearanceColorPair(fill: softAccent, foreground: accent)
        }
    }

    /// The system owns the white label of a swipe action.
    func swipeTint(in environment: EnvironmentValues) -> Color {
        guard primaryAction != nil else { return .accentColor }
        return AppearanceAccentContrast.adjusted(
            accent, in: environment, dark: false,
            increasedContrast: accessibility.increasedContrast, against: [.white]
        )
    }
}

private nonisolated struct AppearanceActionInkKey: EnvironmentKey {
    static let defaultValue: Color? = nil
}

extension EnvironmentValues {
    var appearanceActionInk: Color? {
        get { self[AppearanceActionInkKey.self] }
        set { self[AppearanceActionInkKey.self] = newValue }
    }
}
