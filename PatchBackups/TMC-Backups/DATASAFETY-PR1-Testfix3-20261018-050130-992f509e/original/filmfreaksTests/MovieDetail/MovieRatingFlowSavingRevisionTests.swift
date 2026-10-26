import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingFlowSavingRevisionTests {
    @Test func typingDuringSaveCleanupKeepsTheNewDraftEditableWithoutShowingOldSuccess() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let disk = RatingDraftTestFileAccess()
        let drafts = RatingDraftStore(rootURL: fixture.rootURL, fileAccess: disk, timing: fixture.clock, debounce: 600)
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let context = try #require(session.editor.context)
        session.editor.editFazit(8)
        session.editor.editComment("Ausdrücklich abgegebene Fassung")
        let submittedRevision = try #require(drafts.latestDraft(key: context.key)?.revision)
        disk.pauseNextRemove = true
        let saving = Task { await session.save(movieStore: movies, userStore: users) }
        defer { disk.release.signal() }
        let started = await Task.detached { disk.started.wait(timeout: .now() + 2) == .success }.value
        #expect(started)
        guard started else {
            disk.release.signal()
            _ = await saving.value
            return
        }

        #expect(session.editor.isSaving)
        #expect(session.editor.canEdit)
        #expect(!session.editor.canSubmit)
        let duplicate = await session.save(movieStore: movies, userStore: users)
        #expect(duplicate == nil)
        let newerComment = "Ausdrücklich abgegebene Fassung\n\n  Ein noch nicht abgegebener Zusatz.  "
        session.editor.editComment(newerComment)
        session.editor.editFazit(9)
        let newerRevision = try #require(drafts.latestDraft(key: context.key)?.revision)
        #expect(newerRevision != submittedRevision)
        disk.release.signal()
        let result = await saving.value
        let didCheckpoint = await session.close()

        #expect(result == .savedPendingSync)
        #expect(didCheckpoint)
        #expect(!session.editor.isSaving)
        #expect(session.editor.canEdit)
        #expect(session.editor.canSubmit)
        #expect(session.editor.hasPendingChanges)
        #expect(session.editor.hasDraft)
        #expect(!session.editor.needsConflictChoice)
        #expect(session.editor.content.comment == newerComment)
        #expect(session.editor.content.fazitScore == 9)
        #expect(session.feedbackText == nil)
        #expect(!session.shouldDismiss)
        #expect(movies.movies.first?.ratings.first?.comment == "Ausdrücklich abgegebene Fassung")
        #expect(movies.movies.first?.ratings.first?.fazitScore == 8)
        #expect(movies.pendingRatingChangesCount == 1)
        let restartedDrafts = fixture.makeFlowDraftStore()
        let remaining = try await restartedDrafts.load(key: context.key)
        #expect(remaining?.revision == newerRevision)
        #expect(remaining?.content.comment == newerComment)
        #expect(remaining?.content.fazitScore == 9)
        #expect(remaining?.baseline == movies.movies.first?.ratings.first)
        let reopened = fixture.makeFlowSession(movieStore: movies, draftStore: restartedDrafts)
        await reopened.activate(movieStore: movies, userStore: users)
        #expect(reopened.editor.content.comment == newerComment)
        #expect(reopened.editor.content.fazitScore == 9)
        #expect(reopened.editor.canSubmit)
        #expect(!reopened.editor.needsConflictChoice)
        #expect(fixture.cloud.sent.isEmpty)
    }
}
