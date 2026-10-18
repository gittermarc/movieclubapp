internal import SwiftUI

/// Shared stores change group only after every window has secured its open draft.
/// Outside the shell, the optional hook preserves existing preview/test behavior.
nonisolated struct AppContextTransitionAction: Sendable {
    private let perform: @MainActor @Sendable (
        @escaping @MainActor () -> Void,
        @escaping @MainActor () -> Void
    ) -> Void

    init(_ perform: @escaping @MainActor @Sendable (@escaping @MainActor () -> Void) -> Void) {
        self.perform = { @MainActor operation, _ in perform(operation) }
    }

    init(cancellable perform: @escaping @MainActor @Sendable (
        @escaping @MainActor () -> Void,
        @escaping @MainActor () -> Void
    ) -> Void) {
        self.perform = perform
    }

    @MainActor
    func callAsFunction(_ operation: @escaping @MainActor () -> Void) { perform(operation, {}) }

    @MainActor
    func callAsFunction(_ operation: @escaping @MainActor () -> Void,
                        onCancel: @escaping @MainActor () -> Void) {
        perform(operation, onCancel)
    }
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
