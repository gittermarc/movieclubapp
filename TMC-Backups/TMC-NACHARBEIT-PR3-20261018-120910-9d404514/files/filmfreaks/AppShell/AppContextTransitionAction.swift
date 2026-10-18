internal import SwiftUI

/// Shared stores change group only after every window has secured its open draft.
/// Outside the shell, the optional hook preserves existing preview/test behavior.
nonisolated struct AppContextTransitionAction: Sendable {
    let perform: @MainActor @Sendable (@escaping @MainActor () -> Void) -> Void

    @MainActor
    func callAsFunction(_ operation: @escaping @MainActor () -> Void) { perform(operation) }
}

private nonisolated struct AppContextTransitionActionKey: EnvironmentKey {
    static let defaultValue: AppContextTransitionAction? = nil
}

extension EnvironmentValues {
    var appContextTransition: AppContextTransitionAction? {
        get { self[AppContextTransitionActionKey.self] }
        set { self[AppContextTransitionActionKey.self] = newValue }
    }
}
