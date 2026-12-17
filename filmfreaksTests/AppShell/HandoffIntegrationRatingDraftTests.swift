import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct HandoffIntegrationRatingDraftTests {
    @Test func navigationDuringCleanupPersistsTheRebasedEditBeforeReturning() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "shell-ui-group-a")
        defer { fixture.cleanup() }
        let disk = RatingDraftTestFileAccess()
        #if DEBUG
        let removed = TestEventCounter()
        let rebased = TestEventCounter()
        let access = AppShellUITestDraftCheckpoint(base: disk, checkingRebase: true) { state in
            if state == "removed" { removed.increment() }
            if state == "rebased" { rebased.increment() }
        }
        #else
        let access = disk
        #endif
        let drafts = RatingDraftStore(rootURL: fixture.rootURL, fileAccess: access, timing: fixture.clock, debounce: 600)
        let movies = fixture.makeStore(useCloud: false)
        let users = fixture.makeFlowUsers()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let key = try #require(session.editor.context?.key)
        session.editor.editComment("Abgegeben")
        #expect(await session.close())
        disk.pauseNextRemove = true
        let saving = Task { await session.save(movieStore: movies, userStore: users) }
        let started = TestEventCounter()
        let finished = TestEventCounter()
        let checkpoint = Task { @MainActor in
            try await disk.operationGate.started.wait()
            session.editor.editComment("Abgegeben und weitergeschrieben")
            started.increment()
            defer { finished.increment() }
            return await session.checkpointForNavigation()
        }
        let saved = try await disk.operationGate.whileHeld(operation: saving) {
            try await started.wait()
            #expect(session.editor.isSaving)
            #expect(finished.value == 0)
        }
        let secured = try await checkpoint.value
        #expect(saved == .saved)
        #expect(secured)
        #expect(finished.value == 1)
        let stored = try await fixture.makeFlowDraftStore().load(key: key)
        let draft = try #require(stored)
        let accepted = try #require(movies.movies.first?.ratings.first)
        #expect(accepted.comment == "Abgegeben")
        #expect(movies.movies.first?.ratings.count == 1)
        #expect(draft.content.comment == "Abgegeben und weitergeschrieben")
        #expect(draft.revision == session.editor.draftRevision)
        #expect(draft.baseline == accepted)
        #expect(disk.writes == 2)
        #if DEBUG
        #expect(removed.value == 1)
        #expect(rebased.value == 1)
        #endif
        #expect(fixture.cloud.sent.isEmpty)
    }

    @Test func cancellingOneWaiterAndReplacingTheActivationCannotReleaseNavigation() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore(useCloud: false)
        let users = fixture.makeFlowUsers()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: fixture.makeFlowDraftStore())
        await session.activate(movieStore: movies, userStore: users)
        let editor = session.editor
        editor.editComment("Unverändert")
        let token = try #require(editor.beginSubmission())
        let started = TestEventCounter()
        let cancelled = Task { @MainActor in
            started.increment()
            return await session.checkpointForNavigation()
        }
        let replaced = Task { @MainActor in
            started.increment()
            return await session.checkpointForNavigation()
        }
        try await started.wait(for: 2)
        cancelled.cancel()
        let cancelledResult = await cancelled.value
        #expect(!cancelledResult)
        #expect(editor.isSaving)
        await editor.activate(context: nil, submittedRating: nil, isAvailable: false, isBacklog: false)
        let replacedResult = await replaced.value
        #expect(!replacedResult)
        _ = await editor.completeSubmission(token, result: .notAllowed(message: "Gruppenwechsel"), submittedRating: nil)
        let restored = try await fixture.makeFlowDraftStore().load(key: token.key)
        #expect(restored?.content.comment == "Unverändert")
        #expect(movies.movies.first?.ratings.isEmpty == true)
        #expect(fixture.cloud.sent.isEmpty)
    }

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
