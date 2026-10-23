import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingContinuationRevisionTests {
    @Test(arguments: [false, true])
    func newerInputIncludingTheSameValueWithANewRevisionCannotLeaveTheEditor(returnToSameValue: Bool) async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let session = await f.makeSession()
        f.register(session)
        let original = "Ausdrücklich abgegeben"
        session.editor.editComment(original)
        let originalRevision = session.editor.draftRevision
        let originalInput = session.editor.inputRevision
        f.draftFiles.pauseNextRemove = true
        let saving = Task { await f.advance(session) }
        try await f.draftFiles.operationGate.whileHeld(operation: saving) {
            #expect(session.editor.isSaving && session.editor.canEdit)
            session.editor.editComment("Noch nicht abgegeben")
            if returnToSameValue { session.editor.editComment(original) }
            #expect(session.editor.inputRevision != originalInput)
            #expect(session.editor.draftRevision != originalRevision)
            // A second action cannot enqueue another submission or jump.
            await f.advance(session)
            #expect(f.journal.writes.count == 1)
        }
        #expect(f.dismissals.isEmpty)
        #expect(f.nextRequests.isEmpty)
        #expect(f.model.operationID == nil)
        #expect(f.model.run?.currentRequestID == session.request.id)
        #expect(session.feedbackText?.contains("noch einmal") == true)
        #expect(session.editor.hasPendingChanges)
        #expect(session.editor.content.comment == (returnToSameValue ? original : "Noch nicht abgegeben"))
        #expect(f.movies.movies[0].ratings.first?.comment == original)
        #expect(await session.close())
        let key = try #require(session.editor.context?.key)
        let restarted = RatingDraftStore(rootURL: f.resources.rootURL.appendingPathComponent("drafts"),
            timing: f.clock, debounce: 600)
        #expect(try await restarted.load(key: key)?.revision == session.editor.draftRevision)
    }

    @Test func doubleTapSubmitsOnceAndCannotOpenBeforeTheOldHostActuallyDismisses() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let session = await f.makeSession()
        f.register(session)
        session.editor.editComment("Ein einziger Save")
        f.draftFiles.pauseNextRemove = true
        let saving = Task { await f.advance(session) }
        try await f.draftFiles.operationGate.whileHeld(operation: saving) {
            await f.advance(session)
            #expect(f.journal.writes.count == 1)
            #expect(f.nextRequests.isEmpty)
        }
        try await dataSafetyEventually("The original editor must be ready for dismissal") { f.dismissals.count == 1 }
        await f.advance(session)
        #expect(f.journal.writes.count == 1)
        #expect(f.nextRequests.isEmpty)
        f.didDismiss(session)
        f.didDismiss(session)
        #expect(f.nextRequests.count == 1)
        #expect(f.nextRequests[0].id != session.request.id)
        #expect(f.nextRequests[0].movieId == f.initialMovies[1].id)
    }

    @Test func lateOldSaveAfterDisappearanceCannotPublishOrPresentAnything() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let session = await f.makeSession()
        f.register(session)
        session.editor.editComment("Alter Auftrag")
        f.draftFiles.pauseNextRemove = true
        let saving = Task { await f.advance(session) }
        try await f.draftFiles.operationGate.whileHeld(operation: saving) {
            f.didDismiss(session)
            #expect(f.model.run == nil)
            #expect(f.handoff.activeSessionID == nil)
        }
        #expect(f.journal.writes.count == 1)
        #expect(f.nextRequests.isEmpty)
        #expect(f.dismissals.isEmpty)
        #expect(session.feedbackText == nil)
    }

    @Test func anInputDuringTheFinalCheckpointRetainsTheFiniteRunAndRequiresAnotherSave() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let gate = RatingContinuationCheckpointGate()
        defer { gate.release() }
        let session = await f.makeSession()
        f.register(session, beforeCheckpoint: { await gate.wait() })
        session.editor.editComment("Erste Fassung")
        await f.advance(session)
        try await dataSafetyEventually("Final checkpoint must reach the controlled gate") { gate.started }
        let runID = try #require(f.model.run?.id)
        f.movies.movies.append(Movie(title: "Später hinzugefügt", year: "2026"))
        session.editor.editComment("Neue Fassung während des Checkpoints")
        gate.release()
        try await dataSafetyEventually("Changed input must reject navigation after the checkpoint") {
            !f.handoff.isTransitioning && !f.handoff.hasPendingRequest
        }
        #expect(f.dismissals.isEmpty)
        #expect(f.nextRequests.isEmpty)
        #expect(f.model.run?.id == runID)
        #expect(f.model.presentation(for: session.request)?.remainingCount == 2)
        #expect(session.editor.content.comment == "Neue Fassung während des Checkpoints")
        #expect(session.feedbackText?.contains("noch einmal") == true)
        await f.advance(session)
        try await dataSafetyEventually("An explicit new save must finish the original host") { f.dismissals.count == 1 }
        f.didDismiss(session)
        #expect(f.nextRequests.count == 1)
        #expect(f.model.run?.id == runID)
        #expect(f.model.run?.remainingIDs == [f.initialMovies[2].id])
    }

    @Test(arguments: [false, true])
    func removedCurrentMovieOrChangedSubmittedBaselineCannotUseAnOldAcceptedReceipt(removeMovie: Bool) async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let session = await f.makeSession()
        f.register(session)
        session.editor.editComment("Meine abgegebene Fassung")
        f.draftFiles.pauseNextRemove = true
        let saving = Task { await f.advance(session) }
        try await f.draftFiles.operationGate.whileHeld(operation: saving) {
            if removeMovie { f.movies.movies.removeFirst() }
            else {
                f.movies.movies[0].ratings = [Rating(reviewerId: f.member.id, reviewerName: f.member.name,
                    scores: [:], comment: "Ein inzwischen anderer Beitragsstand")]
            }
            session.refresh(movieStore: f.movies, userStore: f.users)
        }
        #expect(f.nextRequests.isEmpty)
        #expect(f.dismissals.isEmpty)
        #expect(f.model.operationID == nil)
        if !removeMovie {
            #expect(session.editor.content.comment == "Ein inzwischen anderer Beitragsstand")
            #expect(session.feedbackText?.contains("geändert") == true)
        }
    }
}

@MainActor
final class RatingContinuationCheckpointGate {
    private(set) var started = false
    private var isReleased = false
    private var continuation: CheckedContinuation<Void, Never>?
    func wait() async {
        started = true
        if isReleased { return }
        await withCheckedContinuation { continuation = $0 }
    }
    func release() {
        isReleased = true
        continuation?.resume()
        continuation = nil
    }
}
