internal import SwiftUI

/// Optional presentation dependencies for offline previews and isolated UI
/// fixtures. Production inherits nil and keeps the existing person/Safari views.
nonisolated struct MovieDetailPresentationOverrides: Sendable {
    let person: @MainActor @Sendable (_ id: Int, _ name: String, _ role: String?) -> AnyView
    let trailer: @MainActor @Sendable (_ url: URL) -> AnyView
}

private nonisolated struct MovieDetailPresentationOverridesKey: EnvironmentKey {
    static let defaultValue: MovieDetailPresentationOverrides? = nil
}

extension EnvironmentValues {
    var movieDetailPresentationOverrides: MovieDetailPresentationOverrides? {
        get { self[MovieDetailPresentationOverridesKey.self] }
        set { self[MovieDetailPresentationOverridesKey.self] = newValue }
    }
}
