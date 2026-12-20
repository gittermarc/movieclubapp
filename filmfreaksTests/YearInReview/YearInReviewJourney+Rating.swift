#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension YearInReviewJourney {
    private var key: RatingDraftKey {
        RatingDraftKey(groupId: f.group, movieId: f.backlog.id, reviewerId: f.member.id)
    }

    private func drafts() -> RatingDraftStore {
        RatingDraftStore(rootURL: f.resources.rootURL, timing: source.ratingClock, debounce: 600)
    }

    private func session(_ event: MovieNightEvent) async throws -> MovieRatingFlowSession {
        let route = try #require(MovieNightRatingRoute(event: event,
            movies: f.movies, users: f.users, nights: f.nights))
        try #require(route.isCurrent && route.request.movieId == f.backlog.id)
        let session = MovieRatingFlowSession(request: route.request, draftStore: drafts())
        await session.activate(movieStore: f.movies, userStore: f.users)
        try #require(session.editor.context?.key == key && session.editor.canEdit)
        return session
    }

    func checkpoint(_ event: MovieNightEvent) async throws -> UUID {
        let flow = try await session(event)
        flow.editor.editComment(comment)
        let revision = try #require(flow.editor.draftRevision)
        let stored = await flow.checkpointForNavigation()
        try #require(stored)
        flow.didDisappear()
        let persisted = try await drafts().load(key: key)
        #expect(persisted?.revision == revision && persisted?.content.comment == comment)
        let writes = try f.movies.ratingJournal.entries(groupId: f.group)
        #expect(writes.isEmpty)
        return revision
    }

    func continueDraft(_ eventID: UUID, revision: UUID) async throws {
        let handoff = AppRatingHandoffCoordinator()
        let continuation = MovieRatingContinuationModel()
        continuation.bind(movieStore: f.movies, userStore: f.users, handoff: handoff,
            contextProvider: { ClubHomeModel.liveContext(movieStore: f.movies, userStore: f.users) })
        defer { continuation.stop(); handoff.cancelPending() }
        let flow = try await session(f.event(eventID))
        try #require(flow.editor.draftRevision == revision && flow.editor.content.comment == comment)
        try #require(flow.editor.canSubmit)
        let dismissals = TestEventCounter()
        let registered = handoff.register(id: flow.request.id,
            close: { await flow.checkpointForNavigation() }, dismiss: { dismissals.increment() })
        try #require(registered)
        var next: MovieRatingFlowRequest?
        await continuation.saveAndContinue(session: flow, openNext: { runID in
            next = continuation.takeNextRequest(runID: runID)
        })
        try await dataSafetyEventually("Der Textbeitrag muss das Schließen des Editors anfordern.") {
            dismissals.value == 1
        }
        flow.didDisappear()
        continuation.hostDidDisappear(flow.request)
        #expect(next == nil && handoff.activeSessionID == flow.request.id)
        handoff.didDismiss(id: flow.request.id)
        let request = try #require(next)
        #expect(request.movieId == f.watched.id && request.writeContext == f.movies.ratingWriteContext)
        let followUp = MovieRatingFlowSession(request: request, draftStore: drafts(),
            continuationAdmission: { continuation.admits(request) })
        await followUp.activate(movieStore: f.movies, userStore: f.users)
        continuation.hostDidAppear(request)
        #expect(followUp.editor.context?.key.movieId == f.watched.id)
        followUp.didDisappear()
        continuation.hostDidDisappear(request)
        let removed = try await drafts().load(key: key)
        #expect(removed == nil)
    }

    func score(_ eventID: UUID) async throws {
        let flow = try await session(f.event(eventID))
        #expect(flow.editor.content.comment == comment && !flow.editor.hasDraft)
        flow.editor.editFazit(8)
        let result = await flow.save(movieStore: f.movies, userStore: f.users)
        try #require(result == .savedPendingSync)
        flow.didDisappear()
        let removed = try await drafts().load(key: key)
        #expect(removed == nil)
    }

    func pending(_ operation: RatingMutationOperation) throws -> RatingCloudMutation {
        let entries = try f.movies.ratingJournal.entries(groupId: f.group)
        let queue = try #require(f.movies.ratingSyncCoordinator)
        try #require(entries.count == 1 && queue.pendingEntries(groupId: f.group) == entries)
        let mutation = try #require(entries.first?.mutation)
        #expect(mutation.operation == operation)
        #expect(mutation.key == RatingMutationKey(groupId: f.group,
            movieId: f.backlog.id, reviewerId: f.member.id))
        return mutation
    }
}
#endif
