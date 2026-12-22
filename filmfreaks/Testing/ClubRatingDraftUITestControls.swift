internal import SwiftUI

#if DEBUG
/// Read only the metadata that the mounted shell is allowed to see.
@MainActor
struct ClubRatingDraftUITestStatus: View {
    @ObservedObject var catalog: RatingDraftCatalogModel

    var body: some View {
        let snapshot = catalog.snapshot
        let readable = snapshot.summaries.filter(\.canResume)
        let hasFirst = readable.contains { $0.key.movieId == AppShellUITestFixture.movieID }
        let status = catalog.isCurrent(snapshot) ? "\(readable.count)/\(hasFirst)" : "waiting"
        Text(verbatim: status)
            .font(.system(size: 5))
            .accessibilityIdentifier("shell.fixture.drafts.resumable")
    }
}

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
    let session: MovieRatingFlowSession

    func body(content: Content) -> some View {
        let probesEditor = RatingDraftUITestConfiguration.editorCinemaPreset != nil
        content.safeAreaInset(edge: probesEditor ? .top : .bottom) {
            if probesEditor {
                RatingEditorThemeUITestControls(session: session)
            } else if ClubRatingDraftUITestData.probesSubmission {
                if let original = session.request.resumeDraft {
                    ClubRatingDraftSaveStatus(session: session, original: original)
                }
            } else if let actions, ClubRatingDraftUITestData.isEnabled {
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

/// Read from the actual presented editor. No raw fields or error messages
/// enter the status, and a store update cannot manufacture a feedback label.
@MainActor
private struct ClubRatingDraftSaveStatus: View {
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var users: UserStore
    @ObservedObject var session: MovieRatingFlowSession
    let original: ClubRatingDraftSelection

    var body: some View {
        let key = original.summary.key
        let editor = session.editor
        let current = session.isCurrent(movieStore: movies, userStore: users)
            && users.groupActivationID == original.scope.memberGroupActivationID
            && users.selectedUser?.id == key.reviewerId && editor.context?.key == key
        let movie = movies.movies.first { $0.id == key.movieId }
        let count = movie?.ratings.filter { $0.reviewerId == key.reviewerId }.count ?? 0
        let revision = editor.draftRevision == nil ? "none"
            : (editor.draftRevision == original.summary.revision ? "original" : "changed")
        let feedback = session.feedbackText == nil ? "none"
            : (session.feedbackText == MovieRatingSaveResult.saved.feedbackText ? "saved" : "other")
        let status = "ratings=\(count) current=\(current) draft=\(revision) saving=\(editor.isSaving) "
            + "feedback=\(feedback) error=\(editor.errorMessage != nil) departed=\(session.hasDeparted)"
        Text(verbatim: status)
            .font(.system(size: 5))
            .accessibilityIdentifier("shell.fixture.drafts.saveStatus")
    }
}
#endif

extension View {
    @ViewBuilder
    func clubRatingDraftUITestEditorControls(session: MovieRatingFlowSession) -> some View {
        #if DEBUG
        modifier(ClubRatingDraftUITestEditorModifier(session: session))
        #else
        self
        #endif
    }
}
