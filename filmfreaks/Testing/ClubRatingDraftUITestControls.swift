internal import SwiftUI

#if DEBUG
@MainActor
struct ClubRatingDraftUITestControls: View {
    @ObservedObject var fixture: AppShellUITestFixture

    var body: some View {
        Button("Entwurf merken", action: fixture.captureDraftContinuation)
            .accessibilityIdentifier("shell.fixture.drafts.capture")
        Button("Entwurf öffnen", action: fixture.executeDraftContinuation)
            .accessibilityIdentifier("shell.fixture.drafts.execute")
        Button("Entwurf entfernen", action: fixture.removeCapturedDraft)
            .accessibilityIdentifier("shell.fixture.drafts.remove")
        Button("Profil hin und zurück", action: fixture.roundtripDraftProfile)
            .accessibilityIdentifier("shell.fixture.drafts.profileRoundtrip")
        Button("Gruppe hin und zurück", action: fixture.roundtripDraftGroup)
            .accessibilityIdentifier("shell.fixture.drafts.groupRoundtrip")
        Button("Anderen Editor öffnen", action: fixture.openOtherDraftEditor)
            .accessibilityIdentifier("shell.fixture.drafts.otherEditor")
    }
}

nonisolated struct ClubRatingDraftUITestActions: Sendable {
    let execute: @MainActor @Sendable () -> Void
    let profileRoundtrip: @MainActor @Sendable () -> Void
    let remove: @MainActor @Sendable () -> Void

    @MainActor init(fixture: AppShellUITestFixture) {
        execute = { fixture.executeDraftContinuation() }
        profileRoundtrip = { fixture.roundtripDraftProfile() }
        remove = { fixture.removeCapturedDraft() }
    }
}

private nonisolated struct ClubRatingDraftUITestKey: EnvironmentKey {
    static let defaultValue: ClubRatingDraftUITestActions? = nil
}

extension EnvironmentValues {
    var clubRatingDraftUITestActions: ClubRatingDraftUITestActions? {
        get { self[ClubRatingDraftUITestKey.self] }
        set { self[ClubRatingDraftUITestKey.self] = newValue }
    }
}

private struct ClubRatingDraftUITestEditorModifier: ViewModifier {
    @Environment(\.clubRatingDraftUITestActions) private var actions
    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom) {
            if let actions, ClubRatingDraftUITestData.isEnabled {
                HStack {
                    Button("Entwurf öffnen", action: actions.execute)
                        .accessibilityIdentifier("shell.fixture.drafts.execute")
                    Button("Profil hin und zurück", action: actions.profileRoundtrip)
                        .accessibilityIdentifier("shell.fixture.drafts.profileRoundtrip")
                    Button("Entwurf entfernen", action: actions.remove)
                        .accessibilityIdentifier("shell.fixture.drafts.remove")
                }
                .font(.caption).buttonStyle(.bordered).padding(4).background(.bar)
            }
        }
    }
}
#endif

extension View {
    @ViewBuilder
    func clubRatingDraftUITestEditorControls() -> some View {
        #if DEBUG
        modifier(ClubRatingDraftUITestEditorModifier())
        #else
        self
        #endif
    }
}
