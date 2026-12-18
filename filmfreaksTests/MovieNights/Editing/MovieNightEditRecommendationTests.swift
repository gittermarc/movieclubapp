import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightEditRecommendationTests {
    @Test func orderingIsReversibleAndOnlyATapChangesTheDraft() async throws {
        try await withMovieNightEditFixture { f in
            let sample = try await MovieNightEditRecommendationFixture(f)
            defer { sample.filters.stop() }
            let original = [f.backlog.id, sample.alternative.id]
            let draft = sample.form.draft
            let watched = f.movies.movies
            let backlog = f.movies.backlogMovies
            let stored = try await f.local.loadConfirmed()
            let nightFile = await f.local.fileURLForTesting()
            let paths = [f.persistence.fileURLForTesting(kind: .watchedMovies, groupId: f.group),
                f.persistence.fileURLForTesting(kind: .backlogMovies, groupId: f.group), nightFile]
            let before = try paths.map { try Data(contentsOf: $0) }
            let picker = sample.snapshot()
            let input = try #require(picker.request.input)
            #expect(input.acceptedMemberIDs == [f.namesake.id])
            #expect(input.candidates.map(\.id) == original)
            let result = input.calculate()
            #expect(result.acceptedCount == 1 && result.coverage == 1 && result.hasEvidence)
            #expect(result.orderedIDs == [sample.alternative.id, f.backlog.id])
            #expect(picker.rows(using: result).map(\.id) == result.orderedIDs)
            #expect(picker.rows(using: nil).map(\.id) == original)
            #expect(sample.form.draft == draft && !sample.form.hasChanges)
            #expect(sample.form.selectedMovie == f.event.suggestedMovie)

            let chosen = picker.select(sample.alternative.id, search: "")
            let repeated = picker.select(sample.alternative.id, search: "")
            #expect(chosen && !repeated)
            #expect(sample.form.selectedMovie == MovieNightMovieRef(movie: sample.alternative))
            #expect(sample.form.canSave && sample.form.submission == nil)
            #expect(f.movies.movies == watched && f.movies.backlogMovies == backlog)
            #expect(try f.currentPlanningEvent() == f.event)
            f.persistence.flushPendingWritesForTesting()
            await f.nights.flushPendingPersistence()
            let after = try paths.map { try Data(contentsOf: $0) }
            let confirmed = try await f.local.loadConfirmed()
            #expect(after == before && confirmed == stored)
        }
    }

    @Test func searchAndFilterPrecedeRankingAndWithoutMovieCanClearHiddenSelection() async throws {
        try await withMovieNightEditFixture { f in
            let sample = try await MovieNightEditRecommendationFixture(f)
            defer { sample.filters.stop() }
            let unfiltered = sample.snapshot()
            sample.filters.setSearchText("Zug")
            let staleSearch = unfiltered.select(sample.alternative.id, search: "Zug")
            #expect(!staleSearch)
            let byTitle = sample.snapshot(search: "Zug")
            let input = try #require(byTitle.request.input)
            #expect(input.candidates == [sample.alternative])
            #expect(byTitle.rows(using: input.calculate()) == [sample.alternative])
            let outside = byTitle.select(f.backlog.id, search: "Zug")
            #expect(!outside)
            sample.filters.state.genreIDs = [18]
            await sample.filters.waitForPendingCacheReads()
            let staleFilter = byTitle.select(sample.alternative.id, search: "Zug")
            #expect(!staleFilter)
            let empty = sample.snapshot(search: "Zug")
            #expect(empty.visibleMovies.isEmpty)
            #expect(sample.form.selectedMovie == f.event.suggestedMovie && !sample.form.hasChanges)
            let removed = empty.select(nil, search: "Zug")
            #expect(removed && sample.form.selectedMovie == nil && sample.form.canSave)
            let repeated = empty.select(nil, search: "Zug")
            #expect(!repeated)
            #expect(try f.currentPlanningEvent().suggestedMovie == f.event.suggestedMovie)
        }
    }

    @Test func unsavedCanonicalStartChangeRevokesOldRoundButKeepsOrdinaryChoices() async throws {
        try await withMovieNightEditFixture { f in
            let sample = try await MovieNightEditRecommendationFixture(f)
            defer { sample.filters.stop() }
            sample.form.edit { $0.start = f.event.proposedStart.addingTimeInterval(0.0001) }
            let sameTerm = sample.snapshot()
            let input = try #require(sameTerm.request.input)
            #expect(input.acceptedMemberIDs == [f.namesake.id])
            let oldOrder = input.calculate()
            #expect(oldOrder.orderedIDs.first == sample.alternative.id)
            let planned = f.event.proposedStart.addingTimeInterval(600)
            sample.form.edit { $0.start = planned }
            let obsolete = sameTerm.select(sample.alternative.id, search: "")
            #expect(!obsolete && sample.form.selectedMovie == f.event.suggestedMovie)
            let moved = sample.snapshot()
            #expect(moved.request.input == nil && moved.request.issue != nil)
            #expect(moved.rows(using: oldOrder) == sample.form.choices)
            let session = MovieNightRecommendationSession()
            session.isEnabled = true
            let revision = session.revision
            session.update(moved.request, current: { sample.snapshot().request })
            #expect(session.revision == revision && !session.isLoading)
            #expect(session.result(for: moved.request) == nil)
            let chosen = moved.select(sample.alternative.id, search: "")
            #expect(chosen && sample.form.selectedMovie?.movieId == sample.alternative.id)
            #expect(sample.form.draft.start == planned && sample.form.canSave)
            #expect(try f.currentPlanningEvent() == f.event)
        }
    }
}
