import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingContinuationSubmissionTests {
    @Test func threeFilmsLoadAnExistingTextDraftAndWaitForEveryActualDismissal() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let raw = "  Lokaler Entwurf\n\nZweiter Absatz.  "
        try await f.stage(f.initialMovies[1].id, comment: raw)
        let runID = try #require(f.model.start(context: f.context))
        var request = try #require(f.model.takeNextRequest(runID: runID))
        #expect(request.movieId == f.initialMovies[0].id)
        for index in 0..<3 {
            let session = await f.makeSession(request)
            f.register(session)
            #expect(f.model.presentation(for: request)?.remainingCount == 2 - index)
            if index == 1 { #expect(session.editor.content.comment == raw) }
            else { session.editor.editComment("Nur Textbeitrag \(index)") }
            let before = f.nextRequests.count
            await f.advance(session)
            try await dataSafetyEventually("The secured editor must request dismissal") {
                f.dismissals.contains(request.id)
            }
            #expect(f.nextRequests.count == before)
            #expect(f.handoff.activeSessionID == request.id)
            #expect(!session.editor.hasDraft)
            #expect(session.feedbackText == MovieRatingSaveResult.savedPendingSync.feedbackText)
            // onDisappear itself is not the presentation owner's acknowledgement.
            session.didDisappear()
            f.model.hostDidDisappear(request)
            #expect(f.nextRequests.count == before)
            f.handoff.didDismiss(id: request.id)
            if index < 2 {
                request = try #require(f.nextRequests.last)
                #expect(request.movieId == f.initialMovies[index + 1].id)
            }
        }
        #expect(f.model.run == nil)
        #expect(f.model.completionMessage?.contains("keine weiteren") == true)
        #expect(f.movies.movies.allSatisfy { $0.ratings.count == 1 && $0.ratings[0].averageStars == nil })
        #expect(f.movies.movies[1].ratings.first?.comment == "Lokaler Entwurf\n\nZweiter Absatz.")
        #expect(f.movies.movies[2].watchedDate == nil)
        #expect(f.movies.pendingRatingChangesCount == 3)
        #expect(f.transport.sent.isEmpty)
        #expect(f.loader.requestedGroups.isEmpty)
    }

    @Test func ordinarySaveStaysOpenAndBothLocallyAcceptedResultsHaveAnExactReceipt() async throws {
        for useCloud in [false, true] {
            let f = try RatingContinuationTestFixture(useCloud: useCloud)
            defer { f.dispose() }
            let session = await f.makeSession()
            f.register(session)
            session.editor.editComment("Bewusst nur speichern")
            let result = await session.save(movieStore: f.movies, userStore: f.users)
            #expect(result == (useCloud ? .savedPendingSync : .saved))
            #expect(f.model.run == nil)
            #expect(f.nextRequests.isEmpty)
            #expect(f.dismissals.isEmpty)
            #expect(!session.shouldDismiss)
            session.editor.editComment("Eine neue Fassung")
            let attempt = await session.saveForContinuation(movieStore: f.movies, userStore: f.users)
            let receipt = try #require(attempt.receipt)
            #expect(session.canLeave(after: receipt, movieStore: f.movies, userStore: f.users))
            #expect(session.editor.draftRevision == nil)
            session.editor.editComment("Noch neuer")
            #expect(!session.canLeave(after: receipt, movieStore: f.movies, userStore: f.users))
        }
    }

    @Test func emptyConflictAndBacklogNeverAdvanceOrSubmitAnEmptyForm() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let session = await f.makeSession()
        f.register(session)
        await f.advance(session)
        #expect(f.model.run == nil)
        #expect(f.movies.pendingRatingChangesCount == 0)
        session.editor.editComment("Mein Entwurf")
        let existing = Rating(reviewerId: f.member.id, reviewerName: f.member.name,
            scores: [:], comment: "Anderweitiger Textbeitrag")
        f.movies.movies[0].ratings = [existing]
        session.refresh(movieStore: f.movies, userStore: f.users)
        #expect(session.editor.needsConflictChoice)
        let conflict = await session.saveForContinuation(movieStore: f.movies, userStore: f.users)
        #expect(conflict.receipt == nil && conflict.result == nil)
        await f.advance(session)
        #expect(f.nextRequests.isEmpty)
        let moved = f.movies.movies.removeFirst()
        f.movies.backlogMovies.append(moved)
        let rejected = await session.saveForContinuation(movieStore: f.movies, userStore: f.users)
        if case .some(.notAllowed) = rejected.result {} else { Issue.record("Backlog must reject submission") }
        #expect(rejected.receipt == nil)
        #expect(f.movies.pendingRatingChangesCount == 0)
        #expect(f.dismissals.isEmpty)
    }

    @Test func localFailureAndCleanupFailureKeepTheOriginalEditorAndPermitAnExplicitRetry() async throws {
        for cleanupFailure in [false, true] {
            let f = try RatingContinuationTestFixture()
            defer { f.dispose() }
            let session = await f.makeSession()
            f.register(session)
            session.editor.editComment("Nicht verlieren")
            #expect(await session.close())
            f.checkpointFiles.failWrites = !cleanupFailure
            f.draftFiles.failRemoves = cleanupFailure
            await f.advance(session)
            #expect(f.dismissals.isEmpty)
            #expect(f.nextRequests.isEmpty)
            #expect(f.handoff.activeSessionID == session.request.id)
            #expect(session.editor.hasDraft)
            #expect(session.editor.content.comment == "Nicht verlieren")
            #expect(session.editor.errorMessage != nil)
            #expect(session.feedbackText == session.editor.errorMessage)
            #expect(f.movies.pendingRatingChangesCount == (cleanupFailure ? 1 : 0))
            #expect(f.model.operationID == nil)
            f.checkpointFiles.failWrites = false
            f.draftFiles.failRemoves = false
            if cleanupFailure {
                session.refresh(movieStore: f.movies, userStore: f.users)
                #expect(session.editor.needsConflictChoice)
                session.editor.continueDraft()
            }
            await f.advance(session)
            try await dataSafetyEventually("Explicit retry must secure the same editor") { !f.dismissals.isEmpty }
            #expect(f.nextRequests.isEmpty)
            f.didDismiss(session)
            #expect(f.nextRequests.count == 1)
            #expect(f.nextRequests[0].movieId == f.initialMovies[1].id)
        }
    }
}
