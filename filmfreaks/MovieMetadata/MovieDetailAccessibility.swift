internal import SwiftUI

/// Only previews and isolated tests supply an override. Live detail views read
/// the system's read-only accessibility values without changing them.
nonisolated struct MovieDetailAccessibilitySettings: Equatable, Sendable {
    let reduceMotion: Bool
    let reduceTransparency: Bool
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
    @Environment(\.movieDetailAccessibilityOverride) private var settingsOverride

    init() {}

    var wrappedValue: MovieDetailAccessibilitySettings {
        settingsOverride ?? MovieDetailAccessibilitySettings(
            reduceMotion: systemReduceMotion,
            reduceTransparency: systemReduceTransparency
        )
    }
}
