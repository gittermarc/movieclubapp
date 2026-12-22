#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewAcceptanceTests {
    private typealias History = YearInReviewHistory

    @Test func clubReplayAndCancelledShareLeaveTheUnsubmittedDraftAndQueuesIntact() async throws {
        try await run(.club)
    }

    @Test func personalStoryKeepsItsOwnConsentAndOnlyDeliversTheLastApprovedPNG() async throws {
        try await run(.personal)
    }

    private func run(_ perspective: YearInReviewPerspective) async throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let f = try AcceptanceJourneyFixture(includeAlternative: true)
        do {
            try await exercise(f, perspective: perspective)
        } catch {
            await f.cleanup()
            throw error
        }
        await f.cleanup()
    }

    private func exercise(_ f: AcceptanceJourneyFixture, perspective: YearInReviewPerspective) async throws {
        await f.ready()
        f.now = History.now
        f.users.users = History.members
        f.users.selectedUser = History.a
        let movies = perspective == .club ? History.watched : YearInReviewCreditFixture.movies
        f.movies.movies = movies.map { film in
            var item = film
            item.groupId = f.group
            item.posterPath = ShellYearPoster(rawValue: film.id.uuid.15)?.path
            return item
        }
        try f.persistence.saveMoviesImmediately(f.movies.movies, groupId: f.group)
        f.persistence.saveUsers(History.members, groupId: f.group)
        f.installQueues()
        let writer = RatingCoordinatorTestTransport()
        f.movies.configureRatingSync(transport: writer)
        f.movies.restoreAllPendingRatings()
        let timing = AcceptanceJourneyDiscovery().ratingClock
        timing.now = f.now
        let drafts = RatingDraftStore(rootURL: f.resources.rootURL, timing: timing, debounce: 600)
        let key = RatingDraftKey(groupId: f.group, movieId: History.id(15), reviewerId: History.a.id)
        let request = MovieRatingFlowRequest(movieId: History.id(15), writeContext: f.movies.ratingWriteContext,
                                             entry: .ownRating)
        let flow = MovieRatingFlowSession(request: request, draftStore: drafts)
        await flow.activate(movieStore: f.movies, userStore: f.users)
        try #require(flow.editor.canEdit && flow.editor.context?.key == key)
        flow.editor.editComment("Ein Entwurf bleibt ein Entwurf")
        let revision = try #require(flow.editor.draftRevision)
        let saved = await flow.checkpointForNavigation()
        try #require(saved)
        flow.didDisappear()
        await f.nights.flushPendingPersistence()
        f.persistence.flushPendingWritesForTesting()
        let before = try YearInReviewJourneyState(f)
        try await perform(f, perspective: perspective, before: before)
        try before.verify("Öffnung geschlossen")
        let disk = RatingDraftStore(rootURL: f.resources.rootURL, timing: timing, debounce: 600)
        let restored = try await disk.load(key: key)
        #expect(restored?.revision == revision && restored?.content.comment == "Ein Entwurf bleibt ein Entwurf")
        #expect(writer.sent.isEmpty && f.movieTransport.batches.isEmpty && f.nightTransport.batches == 0)
    }

    private func perform(_ f: AcceptanceJourneyFixture, perspective: YearInReviewPerspective,
                         before: YearInReviewJourneyState) async throws {
        let opening = YearInReviewOpening(id: UUID(), context: f.movies.ratingWriteContext)
        defer { opening.close() }
        let zone = try #require(TimeZone(secondsFromGMT: 0))
        let moment = YearInReviewMoment(now: History.now, timeZone: zone, locale: Locale(identifier: "de_DE"))
        let probe = YearInReviewProfileProbe()
        let cover = YearInReviewCoverProbe()
        let owner = opening.start(movies: f.movies, users: f.users, clock: YearInReviewClock { moment },
                                  work: probe.work(), imageClient: cover.client, coverPolicy: cover.policy)
        let model = try #require(owner)
        let club = try await model.finishedSnapshot()
        try #require(club.report.year == 2026 && club.report.totals.filmCount == 5)
        if perspective == .personal { try await model.openPersonalYear() }
        let personal = model.personal
        let run = YearInReviewAcceptanceRun(model: model, state: before)
        try run.play(perspective)
        try await run.share(perspective)
        #expect(model.snapshot == club && model.personal == personal)
        #expect(cover.remote == 0 && cover.reads.count == (perspective == .personal ? 2 : 0))
        #expect(probe.shared.indexes.value == 1 && probe.shared.reports.value == 1)
        #expect(probe.personal.value == (perspective == .personal ? 1 : 0))
    }
}
#endif
