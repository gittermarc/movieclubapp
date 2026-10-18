internal import SwiftUI

#if DEBUG
/// Optional fixture-only hooks. Production navigation still enters the typed shell request.
nonisolated struct AppShellUITestControlsActions: Sendable {
    let openActivity: @MainActor @Sendable () -> Void
    let openDiscover: @MainActor @Sendable () -> Void
    let enqueuePush: @MainActor @Sendable () -> Void
    let toggleDraftFailure: @MainActor @Sendable () -> Void
    let failsDraftWrites: Bool
}

private nonisolated struct AppShellUITestControlsKey: EnvironmentKey {
    static let defaultValue: AppShellUITestControlsActions? = nil
}

extension EnvironmentValues {
    var appShellUITestControls: AppShellUITestControlsActions? {
        get { self[AppShellUITestControlsKey.self] }
        set { self[AppShellUITestControlsKey.self] = newValue }
    }
}

private struct AppShellUITestRatingControlsModifier: ViewModifier {
    @Environment(\.appShellUITestControls) private var controls

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom) {
            if AppShellUITestConfiguration.isEnabled, let controls {
                HStack {
                    Button("Aktivität", action: controls.openActivity)
                        .accessibilityIdentifier("shell.fixture.rating.activity")
                    Button("Entdecken", action: controls.openDiscover)
                        .accessibilityIdentifier("shell.fixture.rating.discover")
                    Button("Push", action: controls.enqueuePush)
                        .accessibilityIdentifier("shell.fixture.rating.push")
                    Button(controls.failsDraftWrites ? "Schreibfehler aus" : "Schreibfehler an",
                           action: controls.toggleDraftFailure)
                        .accessibilityIdentifier("shell.fixture.rating.draftFailure")
                }
                .font(.caption)
                .buttonStyle(.bordered)
                .padding(6)
                .frame(maxWidth: .infinity)
                .background(.bar)
            }
        }
    }
}
#endif

extension View {
    /// Identity in Release and in every ordinary launch, including Debug.
    @ViewBuilder
    func appShellUITestRatingControls() -> some View {
        #if DEBUG
        modifier(AppShellUITestRatingControlsModifier())
        #else
        self
        #endif
    }
}
