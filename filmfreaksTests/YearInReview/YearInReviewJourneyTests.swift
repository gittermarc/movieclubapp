#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewJourneyTests {
    @Test func backlogCompletionDraftAndPendingRatingStayInTheirWatchedYearAcrossRestarts() async throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let source = AcceptanceJourneyDiscovery()
        let fixture = try AcceptanceJourneyFixture(includeAlternative: true, discovery: source)
        let journey = YearInReviewJourney(f: fixture, source: source)
        do {
            try await journey.run()
        } catch {
            await fixture.cleanup()
            throw error
        }
        await fixture.cleanup()
    }
}

/// One real transfer, one local film ID, one reviewer. No simulated "saved" values.
@MainActor
struct YearInReviewJourney {
    let f: AcceptanceJourneyFixture
    let source: AcceptanceJourneyDiscovery
    let transport = RatingCoordinatorTestTransport()
    let screening = YearInReviewHistory.instant("2026-12-31T21:00:00Z")
    let correction = YearInReviewHistory.instant("2027-01-01T00:15:00Z")
    let comment = "Nur im Entwurf und im lokalen Beitrag"

    func run() async throws {
        await f.ready()
        move(to: "2026-12-31T20:00:00Z")
        let event = try await completeNight()
        let original = try movieToken()
        try await check(.unrated)
        let revision = try await checkpoint(event)
        try await check(.unrated, share: .club)

        move(to: "2027-01-02T12:00:00Z")
        try await restart()
        try await check(.unrated)
        try await continueDraft(event.id, revision: revision)
        let text = try pending(.upsert)
        #expect(text.rating?.comment == comment && text.rating?.fazitScore == nil)
        #expect(text.createdAt == f.now)
        try await check(.text)

        move(to: "2027-01-02T12:01:00Z")
        try await score(event.id)
        let number = try pending(.upsert)
        #expect(number.id != text.id && number.rating?.fazitScore == 8)
        #expect(number.createdAt == f.now)
        try await check(.score, share: .personal)
        try await restart()
        let replayedNumber = try pending(.upsert)
        #expect(replayedNumber == number)
        try await check(.score)

        move(to: "2027-01-02T12:02:00Z")
        let result = await f.movies.deleteRating(for: f.backlog.id, reviewerId: f.member.id,
                                                  context: f.movies.ratingWriteContext)
        try #require(result == .savedPendingSync)
        let deletion = try pending(.delete)
        #expect(deletion.id != number.id && deletion.rating == nil)
        #expect(deletion.createdAt == f.now)
        try await check(.unrated)
        try await restart()
        let replayedDeletion = try pending(.delete)
        #expect(replayedDeletion == deletion)
        // The journal must hide the previous durable baseline on a cold load.
        let baseline = try f.persistence.loadMoviesStrict(groupId: f.group)
        #expect(baseline.first { $0.id == f.backlog.id }?.ratings.first?.fazitScore == 8)
        let retained = try movieToken()
        #expect(retained == original)
        try await check(.unrated)

        try correctWatchedDay()
        let revised = try movieToken()
        #expect(revised != original)
        try await check(.corrected)
        try await restart()
        let finalToken = try movieToken()
        let finalDeletion = try pending(.delete)
        let finalEvent = try f.event(event.id)
        #expect(finalToken == revised)
        #expect(finalDeletion == deletion)
        #expect(finalEvent.completion == event.completion)
        try await check(.corrected, share: .club)
    }

    func move(to iso: String) {
        f.now = YearInReviewHistory.instant(iso)
        source.ratingClock.now = f.now
    }
}
#endif
