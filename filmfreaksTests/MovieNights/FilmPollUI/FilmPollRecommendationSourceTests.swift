import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollRecommendationSourceTests {
    @Test func rankedPresetMovesOnlyEligibleRowsAndNeverReordersThePreview() async throws {
        try await withPlanningFixture { f in
            let round = try await FilmPollRecommendationFixture(f)
            let model = round.model
            let removed = f.backlog
            let source = round.preset(61, [round.drama, removed, round.action])
            f.nights.presetsByGroup[f.group] = [source]
            f.nights.persist()
            await f.nights.flushPendingPersistence()
            model.useSource(presetID: source.id)
            round.updateSource()
            let before = try await f.local.loadConfirmed()
            let backlog = f.movies.backlogMovies
            let original = model.draft
            let view = round.snapshot()
            let input = try #require(view.request.input)
            let result = input.calculate()
            let first = round.drama.id
            let best = round.action.id
            #expect(input.candidates.map(\.id) == [first, best])
            #expect(result.orderedIDs == [best, first])
            #expect(result.acceptedCount == 1 && result.coverage == 1)
            #expect(view.rows(using: nil).map(\.id) == [first, removed.id, best])
            let ranked = view.rows(using: result)
            #expect(ranked.map(\.id) == [best, removed.id, first])
            #expect(ranked.first(where: { $0.id == removed.id })?.unavailableReason != nil)
            #expect(result.reasons[removed.id] == nil)
            #expect(round.cacheReads.value == 0 && !round.filters.enrichment.hasStarted)
            #expect(model.draft == original && !model.targetIsConfirmed && !model.canSave)
            #expect(!view.toggle(removed.id, search: ""))
            #expect(!view.toggle(round.comedy.id, search: ""))
            #expect(model.draft.selectedMovieIDs.isEmpty)

            // Choose the lower-ranked film first. A repeated action from
            // that same rendered row must not invert the selection.
            #expect(view.toggle(first, search: ""))
            #expect(!view.toggle(first, search: ""))
            #expect(model.draft.selectedMovieIDs == [first])
            #expect(round.snapshot().toggle(best, search: ""))
            model.confirmTarget()
            model.edit { $0.confirmsCandidates = true }
            let confirmed = model.draft
            let next = round.snapshot()
            let updated = try #require(next.request.input)
            #expect(next.rows(using: updated.calculate()).map(\.id) == [best, removed.id, first])
            #expect(model.draft == confirmed && model.targetIsConfirmed && model.canSave)
            #expect(model.selectedRows.map(\.id) == [first, best])
            #expect(model.submission == nil)
            #expect(f.movies.backlogMovies == backlog)
            await f.nights.flushPendingPersistence()
            let after = try await f.local.loadConfirmed()
            #expect(before == after)
            #expect(after.pollRecords.isEmpty)
        }
    }

    @Test func sourceSwitchAndUpdatedPresetCannotAdmitAnAppendedOldSelection() async throws {
        try await withPlanningFixture { f in
            let round = try await FilmPollRecommendationFixture(f)
            let first = round.preset(61, [round.drama, round.comedy])
            var second = round.preset(62, [round.drama, round.action])
            f.nights.presetsByGroup[f.group] = [first, second]
            let model = round.model
            model.useSource(presetID: first.id)
            round.updateSource()
            let old = round.snapshot()
            model.useSource(presetID: second.id)
            round.updateSource()
            let current = round.snapshot()
            #expect(old.request.key != current.request.key)
            #expect(!old.toggle(round.drama.id, search: ""))
            #expect(current.toggle(round.action.id, search: ""))
            let selected = round.snapshot()
            second.movieRefs = first.movieRefs
            second.updatedAt = PollTestSupport.now.addingTimeInterval(1)
            f.nights.presetsByGroup[f.group] = [first, second]
            round.updateSource()
            let updated = round.snapshot()
            #expect(selected.request.key != updated.request.key)
            #expect(!selected.toggle(round.drama.id, search: ""))
            let extra = try #require(updated.visibleRows.first { $0.id == round.action.id })
            #expect(extra.availability == .available && extra.sourceIssue != nil)
            let input = try #require(updated.request.input)
            #expect(input.candidates.map(\.id) == [round.drama.id, round.comedy.id])
            let ranked = input.calculate()
            #expect(ranked.reasons[extra.id] == nil)
            #expect(updated.rows(using: ranked).last?.id == extra.id)
            #expect(model.selectedRows.map(\.id) == [extra.id])
            #expect(updated.toggle(extra.id, search: ""))
            #expect(model.draft.selectedMovieIDs.isEmpty)
            #expect(!round.snapshot().toggle(extra.id, search: ""))
            f.nights.presetsByGroup[f.group] = [first]
            round.updateSource()
            let missing = round.snapshot()
            #expect(model.currentPreset == nil)
            #expect(missing.request.input == nil && missing.request.issue != nil)
            #expect(!missing.toggle(round.drama.id, search: ""))
            #expect(model.draft.selectedMovieIDs.isEmpty)
        }
    }
}
