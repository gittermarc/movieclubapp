import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AcceptanceRatingPersistenceTests {
    @Test func aPostCompletionTextDraftReloadsFromDiskAndContinuesOnlyAfterActualDismissal() async throws {
        let f = try AcceptanceJourneyFixture()
        let event = try await f.makePlannedEvent()
        f.now = event.proposedStart.addingTimeInterval(7_200)
        let completion = try f.request(event: event)
        #expect(await f.coordinator.complete(completion).isLocallyComplete)

        let drafts = RatingDraftStore(rootURL: f.resources.rootURL, debounce: 600)
        let first = MovieRatingFlowSession(request: .init(movieId: f.backlog.id,
            writeContext: f.movies.ratingWriteContext, entry: .ownRating), draftStore: drafts)
        await first.activate(movieStore: f.movies, userStore: f.users)
        let raw = "  Meine Gedanken nach unserem Filmabend\n\nNur Text, ohne Sterne und ohne Fazit.  "
        first.editor.editComment(raw)
        #expect(await first.checkpointForNavigation())
        let key = try #require(first.editor.context?.key)
        let draft = try #require(try await drafts.load(key: key))
        #expect(draft.content.comment == raw)
        #expect(draft.content.scores.values.allSatisfy { $0 == 0 })
        #expect(draft.content.fazitScore == nil)
        let draftURL = GroupScopedStorage.ratingDraftURL(root: f.resources.rootURL, key: key)
        let savedBytes = try Data(contentsOf: draftURL)

        await f.restart()
        // A fresh owner must read the actual file; the old editor/store is not reused.
        let restoredDrafts = RatingDraftStore(rootURL: f.resources.rootURL, debounce: 600)
        let restored = try #require(try await restoredDrafts.load(key: key))
        #expect(restored == draft)
        #expect(try Data(contentsOf: draftURL) == savedBytes)
        let foreignKey = RatingDraftKey(groupId: f.group, movieId: f.backlog.id, reviewerId: f.namesake.id)
        #expect(try await restoredDrafts.load(key: foreignKey) == nil)
        #expect(f.users.selectedUser?.id == key.reviewerId)
        #expect(f.movies.ratingWriteContext.groupId == key.groupId)

        let session = MovieRatingFlowSession(request: .init(movieId: key.movieId,
            writeContext: f.movies.ratingWriteContext, entry: .ownRating), draftStore: restoredDrafts)
        await session.activate(movieStore: f.movies, userStore: f.users)
        #expect(session.editor.content.comment == raw)
        #expect(session.editor.draftRevision == draft.revision)
        let handoff = AppRatingHandoffCoordinator()
        let continuation = MovieRatingContinuationModel()
        let personalEpoch = UUID()
        continuation.bind(movieStore: f.movies, userStore: f.users, handoff: handoff,
            contextProvider: {
                ClubHomeModel.liveContext(movieStore: f.movies, userStore: f.users,
                    personalActivationID: personalEpoch)
            })
        let dismissal = TestEventCounter()
        var nextRequest: MovieRatingFlowRequest?
        #expect(handoff.register(id: session.request.id,
            close: { await session.checkpointForNavigation() }, dismiss: { dismissal.increment() }))
        await continuation.saveAndContinue(session: session, openNext: { runID in
            nextRequest = continuation.takeNextRequest(runID: runID)
        })
        try await dataSafetyEventually("Die gespeicherte Bewertung muss das echte Sheetende anfordern.") {
            dismissal.value == 1
        }
        #expect(nextRequest == nil)
        #expect(handoff.activeSessionID == session.request.id)
        session.didDisappear()
        continuation.hostDidDisappear(session.request)
        #expect(nextRequest == nil)
        handoff.didDismiss(id: session.request.id)
        #expect(nextRequest?.movieId == f.watched.id)

        let persisted = try #require(try f.persistence.loadMoviesStrict(groupId: f.group).first { $0.id == key.movieId })
        let contribution = try #require(persisted.ratings.first { $0.reviewerId == key.reviewerId })
        #expect(contribution.comment == raw.trimmingCharacters(in: .whitespacesAndNewlines))
        #expect(contribution.scores.values.allSatisfy { $0 == 0 })
        #expect(contribution.fazitScore == nil)
        #expect(contribution.averageStars == nil)
        #expect(contribution.averageScoreNormalizedTo10 == nil)
        #expect(OwnMovieRatingResolver.resolution(in: persisted.ratings,
            selectedUser: f.member, members: f.users.users) == .rating(contribution))
        let context = ClubHomeModel.liveContext(movieStore: f.movies, userStore: f.users,
            personalActivationID: personalEpoch)
        #expect(context.personalRatingContext.status(in: persisted) == .submitted)
        #expect(context.personalRatingContext.status(in: f.watched) == .missing)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let home = ClubHomeSnapshotBuilder.build(input: ClubHomeSnapshotInput(
            context: context, movies: f.movies.movies,
            events: f.nights.events(for: f.group).map(ClubHomeMovieNightInput.init),
            responses: [], goalsByYear: [:], now: f.now,
            calendar: calendar, timeZone: calendar.timeZone))
        #expect(home.missingRatingMovieIDs == [f.watched.id])
        #expect(home.undatedMovieCount == 1)
        #expect(home.nextMovieNight == nil)
        #expect(f.movies.movies.first { $0.id == f.watched.id }?.watchedDate == nil)
        #expect(try await RatingDraftStore(rootURL: f.resources.rootURL).load(key: key) == nil)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        continuation.stop()
        await f.restart()
        #expect(f.movies.movies.first { $0.id == key.movieId }?.ratings == [contribution])
        #expect(f.movies.backlogMovies.isEmpty)
        #expect(f.nights.events(for: f.group).first { $0.id == event.id }?.completion?.completionID == completion.intent.id)
        await f.cleanup()
    }
}
