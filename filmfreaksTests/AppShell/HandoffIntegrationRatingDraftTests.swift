import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct HandoffIntegrationRatingDraftTests {
    @Test func navigationCheckpointIncludesTheLastQueuedEditWithoutSubmittingARating() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let disk = RatingDraftTestFileAccess()
        let drafts = RatingDraftStore(rootURL: fixture.rootURL, fileAccess: disk, timing: fixture.clock, debounce: 600)
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let editor = session.editor
        let key = try #require(editor.context?.key)
        editor.editComment("Mein sichtbarer Entwurf")
        disk.pauseNextWrite = true
        let checkpoint = Task { await session.checkpointForNavigation() }

        let secured = try await disk.operationGate.whileHeld(operation: checkpoint) {
            editor.editComment("Mein sichtbarer Entwurf mit der letzten Eingabe")
        }

        #expect(secured)
        #expect(session.editor === editor)
        #expect(!session.shouldDismiss)
        #expect(movies.movies.first?.ratings.isEmpty == true)
        #expect(movies.pendingRatingChangesCount == 0)
        #expect(fixture.cloud.sent.isEmpty)
        let restored = try await fixture.makeFlowDraftStore().load(key: key)
        #expect(restored?.content.comment == "Mein sichtbarer Entwurf mit der letzten Eingabe")
        #expect(disk.writes == 2)
    }

    @Test func globalNavigationWaitsForTheRealHostDismissalAfterTheDraftIsDurable() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: fixture.makeFlowDraftStore())
        await session.activate(movieStore: movies, userStore: users)
        let key = try #require(session.editor.context?.key)
        session.editor.editComment("Vor dem Wechsel lokal sichern")
        let handoff = AppRatingHandoffCoordinator()
        let dismissalRequested = TestEventCounter()
        var navigationCount = 0
        #expect(handoff.register(
            id: session.request.id,
            close: { await session.checkpointForNavigation() },
            dismiss: { dismissalRequested.increment() }
        ))

        handoff.request { navigationCount += 1 }
        try await dismissalRequested.wait()

        #expect(navigationCount == 0)
        #expect(handoff.activeSessionID == session.request.id)
        let restored = try await fixture.makeFlowDraftStore().load(key: key)
        #expect(restored?.content.comment == "Vor dem Wechsel lokal sichern")
        handoff.didDismiss(id: session.request.id)
        #expect(navigationCount == 1)
        handoff.didDismiss(id: session.request.id)
        #expect(navigationCount == 1)
        #expect(movies.movies.first?.ratings.isEmpty == true)
    }

    @Test func failedDraftWriteKeepsTheSameEditorAndPendingNavigationCanBeRetried() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let disk = RatingDraftTestFileAccess()
        let drafts = RatingDraftStore(rootURL: fixture.rootURL, fileAccess: disk, timing: fixture.clock, debounce: 600)
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let editor = session.editor
        editor.editComment("Dieser Text bleibt bis zum sicheren Wechsel geöffnet")
        disk.failWrites = true
        let handoff = AppRatingHandoffCoordinator()
        let dismissalRequested = TestEventCounter()
        var navigationCount = 0
        #expect(handoff.register(
            id: session.request.id,
            close: { await session.checkpointForNavigation() },
            dismiss: { dismissalRequested.increment() }
        ))

        handoff.request { navigationCount += 1 }
        try await waitForCheckpointFailure(handoff)

        #expect(handoff.hasPendingRequest)
        #expect(!handoff.isTransitioning)
        #expect(handoff.activeSessionID == session.request.id)
        #expect(dismissalRequested.value == 0)
        #expect(navigationCount == 0)
        #expect(session.editor === editor)
        #expect(editor.canEdit)
        #expect(editor.errorMessage != nil)
        #expect(!session.shouldDismiss)
        disk.failWrites = false
        handoff.retry()
        try await dismissalRequested.wait()
        #expect(navigationCount == 0)
        handoff.didDismiss(id: session.request.id)
        #expect(navigationCount == 1)
        #expect(movies.movies.first?.ratings.isEmpty == true)
        #expect(movies.pendingRatingChangesCount == 0)
    }

    private func waitForCheckpointFailure(_ handoff: AppRatingHandoffCoordinator) async throws {
        for _ in 0..<200 {
            if handoff.checkpointFailed { return }
            try await Task.sleep(for: .milliseconds(10))
        }
        Issue.record("The failed draft checkpoint must retain the pending navigation.")
        throw TestEventCounter.Failure.timedOut(expected: 1, observed: 0)
    }
}
