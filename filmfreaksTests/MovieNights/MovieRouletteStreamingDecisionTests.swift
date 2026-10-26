import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRouletteStreamingDecisionTests {
    @Test func expiryBeforeAdoptionRevokesTheWinnerWithoutAnUnfilteredFallback() async {
        let fixture = makeFixture(includeUnknown: false)
        await fixture.session.waitForPendingCacheReads()
        #expect(fixture.model.candidates.map(\.id) == [fixture.movie.id])
        fixture.model.spin()
        await fixture.model.waitForSpinCompletion()
        let revision = fixture.model.poolRevision
        #expect(fixture.model.winningCandidate?.id == fixture.movie.id)

        fixture.clock.advance(61)
        #expect(!fixture.model.validateWinnerForAdoption(candidateID: fixture.movie.id,
            expectedPoolRevision: revision))
        #expect(fixture.model.winningCandidate == nil)
        #expect(fixture.model.candidates.isEmpty)
        #expect(fixture.session.unknownIDs == [fixture.movie.id])
        #expect(fixture.model.decisionReviewMessage != nil)
        fixture.model.spin()
        #expect(!fixture.model.isSpinning)
        #expect(fixture.model.candidates.isEmpty)
        #expect(fixture.movie.watchedDate == nil)
    }

    @Test func expiryRevokesTheOldDecisionEvenWhenUnknownInclusionKeepsTheSamePool() async {
        let fixture = makeFixture(includeUnknown: true)
        await fixture.session.waitForPendingCacheReads()
        fixture.model.spin()
        await fixture.model.waitForSpinCompletion()
        let revision = fixture.model.poolRevision
        fixture.clock.advance(61)

        #expect(!fixture.model.validateWinnerForAdoption(candidateID: fixture.movie.id,
            expectedPoolRevision: revision))
        #expect(fixture.model.candidates.map(\.id) == [fixture.movie.id])
        #expect(fixture.model.poolRevision != revision)
        #expect(fixture.model.winningCandidate == nil)
        #expect(!fixture.model.canSuggestMovieNight)
        #expect(!fixture.model.isSpinning)
    }

    @Test func regionRoundTripCannotRestoreAResultEvenIfBothCountriesHaveTheSameOffer() async {
        let fixture = makeFixture(includeUnknown: false)
        await fixture.session.waitForPendingCacheReads()
        fixture.model.spin()
        await fixture.model.waitForSpinCompletion()
        let revision = fixture.model.poolRevision
        #expect(fixture.model.winningCandidate?.id == fixture.movie.id)

        fixture.session.state.streaming.regionCode = "AT"
        await fixture.session.waitForPendingCacheReads()
        #expect(fixture.model.candidates.map(\.id) == [fixture.movie.id])
        #expect(fixture.model.winningCandidate == nil)
        fixture.session.state.streaming.regionCode = "DE"
        await fixture.session.waitForPendingCacheReads()
        #expect(fixture.model.candidates.map(\.id) == [fixture.movie.id])
        #expect(!fixture.model.validateWinnerForAdoption(candidateID: fixture.movie.id,
            expectedPoolRevision: revision))
        #expect(!fixture.model.isSpinning)
        #expect(fixture.model.winningCandidate == nil)
    }

    private func makeFixture(includeUnknown: Bool) -> Fixture {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let clock = RouletteStreamingClock(start)
        let provider = TMDbWatchProvider(provider_id: 8, provider_name: "Testanbieter",
            logo_path: nil, display_priority: nil)
        let country = TMDbWatchProvidersCountry(link: "https://www.themoviedb.org/movie/42/watch",
            flatrate: [provider], ads: nil, free: nil, rent: nil, buy: nil)
        let reader = MovieSelectionProviderCacheReader { _, _ in
            .confirmed(country, status: .fresh, cachedAt: start, expiresAt: start.addingTimeInterval(60))
        }
        let session = MovieSelectionFilterSession(
            reader: MovieSelectionCacheReader { _ in .init(status: .missing) },
            providerReader: reader, now: { clock.date() })
        let model = MovieRouletteViewModel(selectionFilter: session, spinDelay: {})
        var movie = Movie(title: "Isolierter Streamingfilm", year: "2026", tmdbId: 42)
        movie.groupId = "club"
        model.update(backlogMovies: [movie], currentGroupId: "club", currentGroupName: "Club", presets: [],
            filterContext: .init(context: .init(groupId: "club", activationID: UUID())))
        session.state.streaming = .init(enabled: true, regionCode: "DE", providerIDs: [8])
        session.state.includeUnknown = includeUnknown
        return Fixture(session: session, model: model, movie: movie, clock: clock)
    }

    private struct Fixture {
        let session: MovieSelectionFilterSession
        let model: MovieRouletteViewModel
        let movie: Movie
        let clock: RouletteStreamingClock
    }
}

private nonisolated final class RouletteStreamingClock: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Date

    init(_ value: Date) { self.value = value }

    func date() -> Date {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func advance(_ seconds: TimeInterval) {
        lock.lock()
        defer { lock.unlock() }
        value = value.addingTimeInterval(seconds)
    }
}
