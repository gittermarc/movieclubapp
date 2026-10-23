import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ClubRatingDraftHandoffTests {
    @Test func profileRoundtripDuringEditorActivationCannotPublishTheOriginalDraft() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        try await fixture.prepare()
        let id = fixture.base.data.uuid(1)
        let draft = try await fixture.stage(id)
        let session = try fixture.session(fixture.selection(id))
        fixture.files.pauseNextWrite = true
        let activation = Task { await session.activate(movieStore: fixture.base.movies, userStore: fixture.base.users) }
        try await fixture.files.operationGate.whileHeld(operation: activation) {
            fixture.base.users.selectedUser = fixture.base.users.users.last
            fixture.base.users.selectedUser = fixture.base.data.member
        }
        #expect(session.resumeUnavailableMessage != nil)
        #expect(session.movie(in: fixture.base.movies) == nil)
        #expect(!session.editor.canSubmit)
        #expect(fixture.store.latestDraft(key: draft.key) == draft)
        #expect(fixture.home.missingRatingCount == 1)
        #expect(await session.save(movieStore: fixture.base.movies, userStore: fixture.base.users) == nil)
    }

    @Test func removedDraftAfterResolutionIsExplainedAndCannotOpenAnEmptyNewEditor() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        try await fixture.prepare()
        let id = fixture.base.data.uuid(1)
        let draft = try await fixture.stage(id)
        let session = try fixture.session(fixture.selection(id))
        #expect(try await fixture.store.remove(key: draft.key, matchingRevision: draft.revision))
        await session.activate(movieStore: fixture.base.movies, userStore: fixture.base.users)
        #expect(session.resumeUnavailableMessage != nil)
        #expect(session.editor.context == nil)
        #expect(!session.editor.canEdit)
        #expect(fixture.presentation.resumable.isEmpty)
    }

    @Test func failedExistingCheckpointHoldsResumeUntilRetryAndActualDismissal() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        let data = fixture.base.data
        try await fixture.prepare(movies: [data.movie(1), data.movie(2)])
        try await fixture.stage(data.uuid(1))
        let target = try fixture.selection(data.uuid(1))
        let existing = MovieRatingFlowSession(request: MovieRatingFlowRequest(movieId: data.uuid(2),
            writeContext: fixture.input.context.writeContext, entry: .ownRating), draftStore: fixture.store)
        await existing.activate(movieStore: fixture.base.movies, userStore: fixture.base.users)
        existing.editor.editComment("Dieser andere Editor muss zuerst sicher schließen.")
        let handoff = AppRatingHandoffCoordinator()
        var dismissals = 0
        var completions = 0
        #expect(handoff.register(id: existing.request.id,
            close: { await existing.checkpointForNavigation() }, dismiss: { dismissals += 1 }))
        fixture.files.failWrites = true
        handoff.request {
            if case .navigate(.rating) = fixture.resolve(target) { completions += 1 }
        }
        try await dataSafetyEventually("The failed checkpoint must hold the route") { handoff.checkpointFailed }
        #expect(completions == 0)
        #expect(dismissals == 0)
        #expect(existing.editor.content.comment == "Dieser andere Editor muss zuerst sicher schließen.")
        fixture.files.failWrites = false
        handoff.retry()
        try await dataSafetyEventually("Retry must request actual dismissal") { dismissals == 1 }
        #expect(completions == 0)
        handoff.didDismiss(id: existing.request.id)
        #expect(completions == 1)
        #expect(!handoff.hasPendingRequest)
        #expect(fixture.home.missingRatingCount == 2)
    }

    @Test func changedTargetDuringTheHeldCheckpointNeverRegainsItsOldResumeRights() async throws {
        let fixture = try ClubRatingDraftIntegrationFixture()
        defer { fixture.dispose() }
        try await fixture.prepare()
        let id = fixture.base.data.uuid(1)
        let draft = try await fixture.stage(id)
        let target = try fixture.selection(id)
        let handoff = AppRatingHandoffCoordinator()
        let closed = ClubRatingDraftCloseGate()
        let editorID = UUID()
        var navigations = 0
        var requestedDismissal = false
        defer { closed.finish() }
        #expect(handoff.register(id: editorID, close: { await closed.wait() }, dismiss: { requestedDismissal = true }))
        handoff.request {
            if case .navigate(.rating) = fixture.resolve(target) { navigations += 1 }
        }
        try await dataSafetyEventually("The existing editor must reach its close boundary") { closed.isWaiting }
        #expect(try await fixture.store.remove(key: draft.key, matchingRevision: draft.revision))
        closed.finish()
        try await dataSafetyEventually("The handoff must wait for real dismissal") { requestedDismissal }
        #expect(navigations == 0)
        handoff.didDismiss(id: editorID)
        #expect(navigations == 0)
        #expect(!handoff.hasPendingRequest)
    }
}

@MainActor
private final class ClubRatingDraftCloseGate {
    var continuation: CheckedContinuation<Bool, Never>?
    var isWaiting = false
    func wait() async -> Bool {
        isWaiting = true
        return await withCheckedContinuation { continuation = $0 }
    }
    func finish() { continuation?.resume(returning: true); continuation = nil }
}
