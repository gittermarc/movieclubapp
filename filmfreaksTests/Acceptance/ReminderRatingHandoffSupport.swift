import Foundation
import Testing
@testable import filmfreaks

/// Model the two callbacks of a rating sheet separately. The dismiss closure
/// requests dismissal. Only the sheet owner's didDismiss releases the host.
@MainActor
final class ReminderRatingWindow {
    let session: MovieRatingFlowSession
    let key: RatingDraftKey
    let handoff = AppRatingHandoffCoordinator()
    let dismissals = TestEventCounter()

    init(_ f: ReminderJourneyFixture, movie: Movie, drafts: RatingDraftStore, windowID: UUID) async throws {
        let flow = MovieRatingFlowSession(request: .init(movieId: movie.id,
            writeContext: f.movies.ratingWriteContext, entry: .ownRating), draftStore: drafts)
        await flow.activate(movieStore: f.movies, userStore: f.users)
        session = flow
        key = try #require(flow.editor.context?.key)
        try #require(key == RatingDraftKey(groupId: f.group, movieId: movie.id, reviewerId: f.member.id))
        try #require(flow.editor.canEdit)
        let mounted = handoff.register(id: flow.request.id,
            close: { await flow.checkpointForNavigation() },
            dismiss: { [dismissals] in dismissals.increment() })
        try #require(mounted)
        f.inbox.handoffs.register(windowID: windowID, coordinator: handoff)
    }

    func checkFile(_ text: String, in f: ReminderJourneyFixture) async throws {
        let reader = RatingDraftStore(rootURL: f.resources.rootURL)
        let persisted = try await reader.load(key: key)
        let draft = try #require(persisted)
        #expect(draft.revision == session.editor.draftRevision)
        #expect(draft.content.comment == text)
        #expect(draft.content.fazitScore == nil)
        #expect(draft.content.scores.values.allSatisfy { $0 == 0 })
        #expect(f.movies.movies.first { $0.id == self.key.movieId }?.ratings.isEmpty == true)
        #expect(f.movies.pendingRatingChangesCount == 0)
    }

    func didDismiss() {
        #expect(dismissals.value == 1)
        handoff.didDismiss(id: session.request.id)
    }
}

/// Bind the opening at claim time, before any asynchronous checkpoint. Only
/// the registry's continuation can launch the protected navigation coordinator.
@MainActor
final class ReminderPushHandoff {
    let request: AppPushInbox.Request
    private(set) var starts = 0
    private var navigation: Task<Void, any Error>?

    init(_ f: ReminderJourneyFixture) throws {
        let claim = try f.claim()
        request = claim
        let accepted = f.inbox.handoffForPush(request: claim, windowID: f.windowID, then: { [weak self] in
            guard let self else { return }
            self.starts += 1
            self.navigation = Task { try await f.navigate(claim) }
        }, onCancel: { Issue.record("Die laufende Übergabe wurde abgebrochen.") })
        try #require(accepted)
    }

    func finish() async throws {
        let task = try #require(navigation)
        try await task.value
        #expect(starts == 1)
    }

    func verifySingleOpening(in f: ReminderJourneyFixture) async throws {
        try await finish()
        let target = AppMovieNightSelection(eventID: f.event.id, context: f.movies.ratingWriteContext)
        #expect(f.navigation.clubPath == [.movieNight(target)])
        #expect(f.opened == [f.event.id])
        #expect(f.failure == nil && f.inbox.pendingCount == 0)
    }
}

@MainActor
func withReminderRatingWindow(_ body: @MainActor (ReminderJourneyFixture, ReminderRatingWindow,
    RatingDraftStore, RatingDraftTestFileAccess) async throws -> Void) async throws {
    let f = try await ReminderJourneyFixture()
    let disk = RatingDraftTestFileAccess()
    let clock = RatingCoordinatorTestClock()
    clock.now = f.now
    let drafts = RatingDraftStore(rootURL: f.resources.rootURL, fileAccess: disk, timing: clock, debounce: 600)
    do {
        let window = try await ReminderRatingWindow(f, movie: f.watched, drafts: drafts, windowID: f.windowID)
        try await body(f, window, drafts, disk)
    } catch {
        await f.cleanup()
        throw error
    }
    await f.cleanup()
}
