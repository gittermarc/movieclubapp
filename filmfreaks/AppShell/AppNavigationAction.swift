internal import SwiftUI

/// Feature entry points send intentions to their window's shell.
nonisolated struct AppNavigationAction: Sendable {
    let perform: @MainActor @Sendable (AppNavigationIntent) -> Void

    @MainActor
    func callAsFunction(_ intent: AppNavigationIntent) { perform(intent) }
}

private nonisolated struct AppNavigationActionKey: EnvironmentKey {
    static let defaultValue = AppNavigationAction(perform: { _ in })
}

extension EnvironmentValues {
    var appNavigation: AppNavigationAction {
        get { self[AppNavigationActionKey.self] }
        set { self[AppNavigationActionKey.self] = newValue }
    }
}
