import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AcceptanceRecommendationJourneyTests {
    @Test func aReweightedHitKeepsItsStoreIdentityThroughTwoPollsTransferAndRating() async throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let source = AcceptanceJourneyDiscovery()
        let f = try AcceptanceJourneyFixture(discovery: source)
        do {
            await f.ready()
            let id = try await chooseAndInterrupt(f)
            await f.restart()
            try await restoreAndRetry(f, id: id)
            let scheduled = try await f.rescheduledRound()
            let chosen = try await f.adoptRecommendation(for: scheduled, movieID: id)
            f.now = chosen.proposedStart.addingTimeInterval(60)
            source.ratingClock.now = f.now
            let request = try f.request(event: chosen, movieID: id)
            let result = await f.coordinator.complete(request)
            try #require(result.isLocallyComplete)
            let finished = try f.event(chosen.id)
            #expect(finished.completion?.actualMovie?.movieId == id)
            #expect(f.homeSnapshot().nextMovieNight == nil)
            let watched = try #require(f.persistence.loadMoviesStrict(groupId: f.group).first { $0.id == id })
            #expect(watched.watchedDate == request.intent.completion.watchedDate)
            #expect(watched.addedById == f.member.id && watched.tmdbId == 202)
            try await rateAfterRelaunch(f, event: finished, id: id)
            try await verifyFinalState(f, event: finished, id: id)
            await f.cleanup()
        } catch {
            await f.cleanup()
            throw error
        }
    }

    private func chooseAndInterrupt(_ f: AcceptanceJourneyFixture) async throws -> UUID {
        let window = try await AcceptanceJourneySearch(f)
        defer { window.model.suspend() }
        try await window.rerate(f)
        let id = try await window.insert()
        let source = window.source
        try await dataSafetyEventually("Quick-add must run the optional local details load.") {
            source.detailGate.isHolding
        }
        let card = try MovieSearchPerspectiveExamples.item(window.model, id: 201)
        try #require(window.model.acceptsCard(card, action: .hide, context: window.collection.actionContext))
        let context = try #require(window.feedback.context)
        let hidden = await window.feedback.hide(movieID: card.result.id, context: context)
        try #require(hidden != nil)
        await window.load()
        #expect(window.cards.count == 11 && !window.cards.contains(201))
        f.persistence.flushPendingWritesForTesting()
        let initial = try f.persistence.loadBacklogMoviesStrict(groupId: f.group)
        #expect(initial.filter { $0.tmdbId == 202 }.map(\.id) == [id])
        let queue = try #require(f.movies.quickAddEnrichmentQueue)
        await queue.cancelAll()
        source.detailGate.release()
        try await dataSafetyEventually("Release the interrupted local request.") { source.detailGate.hasFinished }
        #expect(source.details == [202])
        return id
    }

    private func restoreAndRetry(_ f: AcceptanceJourneyFixture, id: UUID) async throws {
        let discovery = try #require(f.discovery)
        let subscriptions = discovery.plans
        let window = try await AcceptanceJourneySearch(f)
        defer { window.model.suspend() }
        let stored = try #require(f.movies.backlogMovies.first { $0.id == id })
        #expect(stored.tmdbId == 202 && stored.genreIds?.isEmpty != false)
        #expect(window.source.plans == subscriptions + [[11, 12]])
        #expect(window.source.pages == [11, 12])
        #expect(!window.cards.contains(202) && !window.cards.contains(201))
        let hidden = try #require(window.feedback.entries.first { $0.movieID == 201 })
        let context = try #require(window.feedback.context)
        let undone = await window.feedback.undo(hidden, context: context)
        try #require(undone)
        await window.load()
        #expect(window.cards.contains(201) && !window.cards.contains(202))
        let replayed = try window.replay()
        let existing = try #require(replayed)
        #expect(!existing.didInsert && existing.movie.id == id)
        try await dataSafetyEventually("A retry must enrich the original UUID in place.") {
            f.movies.backlogMovies.first { $0.id == id }?.genreIds == [18]
        }
        f.persistence.flushPendingWritesForTesting()
        let storedAgain = try f.persistence.loadBacklogMoviesStrict(groupId: f.group)
        #expect(storedAgain.filter { $0.tmdbId == 202 }.map(\.id) == [id])
        #expect(storedAgain.first { $0.id == id }?.genreIds == [18])
        #expect(window.source.details == [202, 202])
        #expect(window.source.pages == [11, 12])
    }
}
