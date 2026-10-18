internal import SwiftUI

/// A window's existing, activation-checked context actions. Standalone sheets
/// have no shell context and retain their own navigation chrome.
nonisolated struct AppShellContextAction: Sendable {
    let perform: @MainActor @Sendable (ClubContextAction) -> Void

    @MainActor
    func callAsFunction(_ action: ClubContextAction) { perform(action) }
}

private nonisolated struct AppShellContextActionKey: EnvironmentKey {
    static let defaultValue: AppShellContextAction? = nil
}

extension EnvironmentValues {
    var appShellContextAction: AppShellContextAction? {
        get { self[AppShellContextActionKey.self] }
        set { self[AppShellContextActionKey.self] = newValue }
    }
}
