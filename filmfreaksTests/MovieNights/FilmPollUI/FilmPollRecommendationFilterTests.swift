import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollRecommendationFilterTests {
    @Test func genreAndSearchLimitTheRankedSubsetButHiddenSelectionsRemainRemovable() async throws {
        try await withPlanningFixture { f in
            let round = try await FilmPollRecommendationFixture(f)
            let filters = round.filters
            let hidden = round.drama.id
            let best = round.action.id
            try #require(round.snapshot().toggle(hidden, search: ""))
            let before = round.snapshot()
            let selection = round.model.draft
            filters.state.genreIDs = [28, 35]
            await filters.waitForPendingCacheReads()
            let byGenre = round.snapshot()
            #expect(before.request.key != byGenre.request.key)
            #expect(!before.toggle(best, search: ""))
            #expect(byGenre.visibleRows.map(\.id) == [best, round.comedy.id])
            #expect(byGenre.hiddenSelectedRows.map(\.id) == [hidden])

            filters.setSearchText("Berlin")
            let byTitle = round.snapshot("Berlin")
            #expect(byGenre.request.key != byTitle.request.key)
            #expect(!byGenre.toggle(best, search: "Berlin"))
            #expect(!byTitle.toggle(round.comedy.id, search: "Berlin"))
            let input = try #require(byTitle.request.input)
            #expect(input.candidates.map(\.id) == [best])
            #expect(byTitle.rows(using: input.calculate()).map(\.id) == [best])
            #expect(byTitle.hiddenSelectedRows.map(\.id) == [hidden])
            #expect(round.model.draft == selection)
            #expect(byTitle.toggle(hidden, search: "Berlin"))
            #expect(!byTitle.toggle(hidden, search: "Berlin"))
            #expect(round.model.draft.selectedMovieIDs.isEmpty)

            filters.stop()
            round.updateSource()
            let first = round.snapshot()
            filters.stop()
            round.updateSource()
            let reopened = round.snapshot()
            #expect(first.request.key.filterActivation != reopened.request.key.filterActivation)
            #expect(!first.toggle(best, search: ""))
            #expect(reopened.toggle(best, search: ""))
            #expect(round.model.draft.selectedMovieIDs == [best])
        }
    }

    @Test func removingTheSelectedFilmDoesNotRequireRenewedStreamingProof() async throws {
        try await withPlanningFixture { f in
            let round = try await FilmPollRecommendationFixture(f)
            let filters = round.filters
            defer { filters.stop() }
            filters.state.streaming = .init(enabled: true, regionCode: "DE", providerIDs: [8],
                                            offerTypes: [.flatrate])
            await filters.waitForPendingCacheReads()
            let id = round.action.id
            try #require(round.snapshot().toggle(id, search: ""))
            let selected = round.snapshot()
            round.ticks.increment()
            #expect(!filters.includes(id))
            #expect(round.snapshot().hiddenSelectedRows.map(\.id) == [id])
            #expect(selected.toggle(id, search: ""))
            #expect(round.model.draft.selectedMovieIDs.isEmpty)
            #expect(!filters.enrichment.hasStarted)
        }
    }

    @Test func expiredProviderEvidenceRejectsTheOldTapEvenWhenUnknownFilmsStayInThePool() async throws {
        try await withPlanningFixture { f in
            let round = try await FilmPollRecommendationFixture(f)
            let filters = round.filters
            filters.state.includeUnknown = true
            filters.state.streaming = .init(enabled: true, regionCode: "DE", providerIDs: [8],
                                            offerTypes: [.flatrate])
            await filters.waitForPendingCacheReads()
            let best = round.action.id
            let fresh = round.snapshot()
            let revision = filters.revision
            let pool = filters.poolIDs
            let reads = round.cacheReads.value
            try #require(pool.count == 3 && reads == 3)
            try #require(filters.evaluation(for: best).status == .matching)
            let input = try #require(fresh.request.input)
            #expect(input.calculate().orderedIDs.first == best)
            #expect(filters.metadataCandidateIDs.isEmpty)

            round.ticks.increment()
            // No timer, store publication or tap has advanced the revision.
            // The currently projected request must still reject the old proof.
            let expired = round.snapshot()
            #expect(filters.revision == revision && filters.poolIDs == pool)
            #expect(expired.request.key != fresh.request.key)
            #expect(!fresh.toggle(best, search: ""))
            #expect(round.model.draft.selectedMovieIDs.isEmpty)
            filters.refreshDecision()
            #expect(filters.revision != revision && filters.poolIDs == pool)
            #expect(filters.evaluation(for: best).status == .unknown)
            let next = round.snapshot()
            #expect(next.request.key != fresh.request.key)
            let budget = filters.metadataCandidateIDs
            #expect(budget == [21, 22, 23])
            let updated = try #require(next.request.input)
            #expect(next.rows(using: updated.calculate()).first?.id == best)
            #expect(filters.metadataCandidateIDs == budget)
            #expect(next.toggle(best, search: ""))
            #expect(round.model.draft.selectedMovieIDs == [best])
            filters.state.includeUnknown = false
            let strict = round.snapshot()
            #expect(strict.visibleRows.isEmpty && strict.hiddenSelectedRows.map(\.id) == [best])
            #expect(strict.toggle(best, search: ""))
            #expect(round.model.draft.selectedMovieIDs.isEmpty)
            #expect(round.cacheReads.value == reads && !filters.enrichment.hasStarted)
        }
    }
}
