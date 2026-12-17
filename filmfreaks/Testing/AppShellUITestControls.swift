internal import SwiftUI

#if DEBUG
import Foundation

/// Optional fixture-only hooks. Production navigation still enters the typed shell request.
nonisolated struct AppShellUITestControlsActions: Sendable {
    let openActivity: @MainActor @Sendable () -> Void
    let openDiscover: @MainActor @Sendable () -> Void
    let enqueuePush: @MainActor @Sendable () -> Void
    let toggleDraftFailure: @MainActor @Sendable () -> Void
    let failsDraftWrites: Bool
    let draftWriteHeld: Bool
    let makeNarrow: @MainActor @Sendable () -> Void
    let makeWide: @MainActor @Sendable () -> Void
    let releaseDraftOperations: @MainActor @Sendable () -> Void
    let releasePushRefresh: @MainActor @Sendable () -> Void
    let removeMovie: @MainActor @Sendable () -> Void
    let reportMovieDetail: @MainActor @Sendable (UUID, Bool) -> Void
    let acceptanceShell: AppShellState?
    let detailCount: Int
}

private nonisolated struct AppShellUITestControlsKey: EnvironmentKey {
    static let defaultValue: AppShellUITestControlsActions? = nil
}

private nonisolated struct AppShellUITestSettingsActionKey: EnvironmentKey {
    static let defaultValue: (@MainActor @Sendable () -> Void)? = nil
}

extension EnvironmentValues {
    var appShellUITestControls: AppShellUITestControlsActions? {
        get { self[AppShellUITestControlsKey.self] }
        set { self[AppShellUITestControlsKey.self] = newValue }
    }

    var appShellUITestOpenSettings: (@MainActor @Sendable () -> Void)? {
        get { self[AppShellUITestSettingsActionKey.self] }
        set { self[AppShellUITestSettingsActionKey.self] = newValue }
    }
}

private struct AppShellUITestRatingControlsModifier: ViewModifier {
    let request: MovieRatingFlowRequest
    @Environment(\.appShellUITestControls) private var controls
    @Environment(\.appShellUITestRefreshGate) private var gate
    @Environment(\.appShellUITestOpenSettings) private var openSettings

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom) {
            if let controls, let shell = controls.acceptanceShell {
                AppShellUITestAcceptanceRatingStatus(shell: shell, request: request,
                                                    detailCount: controls.detailCount)
            } else if AppShellUITestConfiguration.isEnabled,
                      !ProcessInfo.processInfo.arguments.contains("-shell-ui-refresh-editor-viewport"),
                      !ClubRatingDraftUITestData.probesSubmission, let controls {
                VStack(spacing: 4) {
                    if AppShellUITestConfiguration.holdsDraftCleanup {
                        // Only the two navigation actions and the real queue release
                        // belong to this scenario. An edit cannot arm a write failure.
                        HStack {
                            pushButton(controls)
                            settingsButton
                        }
                        if let gate { AppShellUITestCleanupRelease(controls: controls, gate: gate) }
                    } else {
                        HStack {
                            Button("Aktivität", action: controls.openActivity)
                                .accessibilityIdentifier("shell.fixture.rating.activity")
                            Button("Entdecken", action: controls.openDiscover)
                                .accessibilityIdentifier("shell.fixture.rating.discover")
                            pushButton(controls)
                            Button(controls.failsDraftWrites ? "Schreibfehler aus" : "Schreibfehler an",
                                   action: controls.toggleDraftFailure)
                                .accessibilityIdentifier("shell.fixture.rating.draftFailure")
                        }
                        HStack {
                            settingsButton
                            Button("Schmal", action: controls.makeNarrow)
                                .accessibilityIdentifier("shell.fixture.rating.resize.compact")
                            Button("Fensterbreite", action: controls.makeWide)
                                .accessibilityIdentifier("shell.fixture.rating.resize.wide")
                            Button("Film entfernen", action: controls.removeMovie)
                                .accessibilityIdentifier("shell.fixture.rating.removeMovie")
                        }
                    }
                    if AppShellUITestConfiguration.holdsReminderCheckpoint {
                        Text(controls.draftWriteHeld ? "1" : "0")
                            .accessibilityIdentifier("shell.fixture.rating.writeHeld")
                    }
                    if AppShellUITestConfiguration.holdsReminderCheckpoint && !AppShellUITestConfiguration.holdsDraftCleanup {
                        Button("Entwurfsoperation freigeben", action: controls.releaseDraftOperations)
                            .accessibilityIdentifier("shell.fixture.rating.releaseDraft")
                            .accessibilityValue(controls.draftWriteHeld ? "held" : "idle")
                    }
                    if AppShellUITestConfiguration.holdsPushRefresh {
                        Button("Push-Refresh freigeben", action: controls.releasePushRefresh)
                            .accessibilityIdentifier("shell.fixture.rating.releasePushRefresh")
                    }
                }
                .font(.caption)
                .buttonStyle(.bordered)
                .padding(6)
                .frame(maxWidth: .infinity)
                .background(.bar)
            }
        }
    }

    private func pushButton(_ controls: AppShellUITestControlsActions) -> some View {
        Button("Push", action: controls.enqueuePush)
            .accessibilityIdentifier("shell.fixture.rating.push")
    }

    @ViewBuilder private var settingsButton: some View {
        if let openSettings {
            Button("Einstellungen", action: openSettings)
                .accessibilityIdentifier("shell.fixture.rating.settings")
        }
    }
}

private struct AppShellUITestCleanupRelease: View {
    let controls: AppShellUITestControlsActions
    @ObservedObject var gate: AppShellUITestRefreshGate

    var body: some View {
        Button("Entwurfsoperation freigeben", action: controls.releaseDraftOperations)
            .accessibilityIdentifier("shell.fixture.rating.releaseDraft")
            .accessibilityValue(Text(verbatim: controls.draftWriteHeld ? "held" : (gate.draftCheckpoint ?? "idle")))
    }
}

/// Counts actual mounted detail views. No second feature view is constructed by the probe.
private struct AppShellUITestMovieDetailProbeModifier: ViewModifier {
    @Environment(\.appShellUITestControls) private var controls
    @State private var token = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear { controls?.reportMovieDetail(token, true) }
            .onDisappear { controls?.reportMovieDetail(token, false) }
    }
}
#endif

extension View {
    /// Exposes the shell's real guarded presentation entry only to the opt-in fixture.
    @ViewBuilder
    func appShellUITestSettingsAction(_ action: @escaping @MainActor @Sendable () -> Void) -> some View {
        #if DEBUG
        if AppShellUITestConfiguration.isEnabled {
            environment(\.appShellUITestOpenSettings, action)
        } else {
            self
        }
        #else
        self
        #endif
    }

    /// Identity in Release and in every ordinary launch, including Debug.
    @ViewBuilder
    func appShellUITestRatingControls(request: MovieRatingFlowRequest) -> some View {
        #if DEBUG
        modifier(AppShellUITestRatingControlsModifier(request: request))
            .appShellUITestRefreshControls()
        #else
        self
        #endif
    }

    @ViewBuilder
    func appShellUITestMovieDetailProbe() -> some View {
        #if DEBUG
        modifier(AppShellUITestMovieDetailProbeModifier())
        #else
        self
        #endif
    }
}
