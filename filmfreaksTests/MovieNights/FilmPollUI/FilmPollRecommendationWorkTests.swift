import Testing
@testable import filmfreaks

@MainActor
struct FilmPollRecommendationWorkTests {
    @Test func inactiveOrderDoesNotRankEvenWithValidInputsAndChangingFilters() async throws {
        try await withPlanningFixture { f in
            let round = try await FilmPollRecommendationFixture(f)
            let count = TestEventCounter()
            let session = MovieNightRecommendationSession { input in
                count.increment()
                return input.calculate()
            }
            defer { session.stop(); round.filters.stop() }
            let initial = round.snapshot().request
            try #require(initial.input != nil)
            session.update(initial, current: { round.snapshot().request })
            #expect(!session.isLoading)
            round.filters.state.genreIDs = [28, 35]
            await round.filters.waitForPendingCacheReads()
            let filtered = round.snapshot().request
            try #require(filtered.input != nil && filtered.key != initial.key)
            session.update(filtered, current: { round.snapshot().request })
            #expect(!session.isLoading && session.revision == 0)
            #expect(count.value == 0)

            session.isEnabled = true
            session.update(filtered, current: { round.snapshot().request })
            try await dataSafetyEventually("Wait for the only requested calculation.") {
                session.result(for: filtered) != nil
            }
            session.update(filtered, current: { round.snapshot().request })
            #expect(!session.isLoading && count.value == 1)
            session.isEnabled = false
            let stopped = session.revision
            round.filters.setSearchText("Berlin")
            let searched = round.snapshot("Berlin").request
            try #require(searched.input != nil && searched.key != filtered.key)
            session.update(searched, current: { round.snapshot("Berlin").request })
            #expect(session.revision == stopped && !session.isLoading)
            #expect(session.result(for: filtered) == nil)
            #expect(count.value == 1)
            #expect(round.cacheReads.value == 0 && !round.filters.enrichment.hasStarted)
            #expect(round.model.draft.selectedMovieIDs.isEmpty)
        }
    }
}
