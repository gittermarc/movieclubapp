internal import SwiftUI

/// Shared by the existing detail and Club presentations. Only previews and
/// isolated tests override these values; live views read the system settings.
nonisolated struct MovieDetailAccessibilitySettings: Equatable, Sendable {
    let reduceMotion: Bool
    let reduceTransparency: Bool
    let increasedContrast: Bool

    init(reduceMotion: Bool, reduceTransparency: Bool, increasedContrast: Bool = false) {
        self.reduceMotion = reduceMotion
        self.reduceTransparency = reduceTransparency
        self.increasedContrast = increasedContrast
    }
}

private nonisolated struct MovieDetailAccessibilityOverrideKey: EnvironmentKey {
    static let defaultValue: MovieDetailAccessibilitySettings? = nil
}

extension EnvironmentValues {
    var movieDetailAccessibilityOverride: MovieDetailAccessibilitySettings? {
        get { self[MovieDetailAccessibilityOverrideKey.self] }
        set { self[MovieDetailAccessibilityOverrideKey.self] = newValue }
    }
}

@propertyWrapper
struct MovieDetailAccessibility: DynamicProperty {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.accessibilityReduceTransparency) private var systemReduceTransparency
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.movieDetailAccessibilityOverride) private var settingsOverride

    init() {}

    var wrappedValue: MovieDetailAccessibilitySettings {
        settingsOverride ?? MovieDetailAccessibilitySettings(
            reduceMotion: systemReduceMotion,
            reduceTransparency: systemReduceTransparency,
            increasedContrast: systemContrast == .increased
        )
    }
}
