import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightEditRecommendationBoundaryTests {
    nonisolated enum Invalidation: CaseIterable, Sendable {
        case ambiguousEvent, completed, permission, groupRoundTrip, profileRoundTrip
    }

    @Test(arguments: Invalidation.allCases)
    func invalidationBlocksRecommendationsAndObsoleteActions(_ change: Invalidation) async throws {
        try await withMovieNightEditFixture { f in
            let sample = try await MovieNightEditRecommendationFixture(f)
            defer { sample.filters.stop() }
            sample.form.edit { $0.note = "Lokale Notiz" }
            let draft = sample.form.draft
            let previous = sample.snapshot()
            let input = try #require(previous.request.input)
            #expect(input.calculate().hasEvidence)
            switch change {
            case .ambiguousEvent:
                f.nights.eventsByGroup[f.group] = [f.event, f.event]
            case .completed:
                f.nights.eventsByGroup[f.group] = [try CompletionTestData.completed(f.event)]
                #expect(sample.form.currentIssue != nil)
            case .permission:
                f.control.allowed = false
            case .groupRoundTrip:
                f.activate("completion-other")
                f.activate(f.group)
            case .profileRoundTrip:
                f.users.selectedUser = f.namesake
                f.users.selectedUser = f.member
            }
            sample.updateSource()
            let current = sample.snapshot()
            #expect(current.request.input == nil && current.request.issue != nil)
            let added = previous.select(sample.alternative.id, search: "")
            let removed = previous.select(nil, search: "")
            #expect(!added && !removed)
            #expect(sample.form.draft == draft)
        }
    }

    @Test func conflictRequiresExplicitReviewEvenIfTheTermAndMovieAreUnchanged() async throws {
        try await withMovieNightEditFixture { f in
            let sample = try await MovieNightEditRecommendationFixture(f)
            defer { sample.filters.stop() }
            let old = sample.snapshot()
            let command = MovieNightEventChange(baseline: f.event, note: .set("Anderer Hinweis"),
                requestedAt: f.control.instant.addingTimeInterval(1))
            let result = await f.nights.apply(command, authority: f.planningAuthority())
            try #require(result == .confirmed(command.operationID))
            #expect(sample.form.requiresReview && sample.form.canReview)
            let pending = sample.snapshot()
            #expect(pending.request.input == nil && pending.request.issue != nil)
            let blocked = pending.select(sample.alternative.id, search: "")
            #expect(!blocked && sample.form.selectedMovie == f.event.suggestedMovie)
            sample.form.reviewLatest()
            let obsolete = old.select(sample.alternative.id, search: "")
            #expect(!obsolete && !sample.form.hasChanges)
            let fresh = sample.snapshot()
            let input = try #require(fresh.request.input)
            #expect(input.acceptedMemberIDs == [f.namesake.id])
            #expect(input.event.note == "Anderer Hinweis")
        }
    }

    @Test(arguments: [false, true])
    func changedGenreCannotUsePreviousFilterFactsBeforeTheBindingUpdates(moved: Bool) async throws {
        try await withMovieNightEditFixture { f in
            let sample = try await MovieNightEditRecommendationFixture(f)
            defer { sample.filters.stop() }
            if moved { sample.form.edit { $0.start = f.event.proposedStart.addingTimeInterval(600) } }
            sample.filters.state.genreIDs = [28]
            await sample.filters.waitForPendingCacheReads()
            try #require(sample.snapshot().visibleMovies == [sample.alternative])
            var changed = sample.alternative
            changed.genreIds = [18]
            f.movies.backlogMovies = [f.backlog, changed]
            let between = sample.snapshot()
            #expect(between.request.input == nil)
            let accepted = between.select(changed.id, search: "")
            #expect(!accepted && sample.form.selectedMovie == f.event.suggestedMovie)
            sample.updateSource()
            #expect(sample.snapshot().visibleMovies.isEmpty)
        }
    }

    @Test func transferRevokesTheReplacementLeaseEvenAfterReinsertion() async throws {
        try await withMovieNightEditFixture { f in
            let sample = try await MovieNightEditRecommendationFixture(f)
            defer { sample.filters.stop() }
            let action = sample.alternative
            let chosen = sample.snapshot().select(action.id, search: "")
            try #require(chosen && sample.form.canSave)
            let held = sample.snapshot()
            let moved = f.movies.addMovie(action, to: .watched, selectedUser: f.member)
            try #require(moved?.didInsert == true)
            sample.updateSource()
            let after = sample.snapshot()
            #expect(after.sourceMovies == [f.backlog])
            #expect(sample.form.selectionIssue != nil && !sample.form.canSave)
            f.movies.movies.removeAll { $0.id == action.id }
            f.movies.backlogMovies.append(action)
            sample.updateSource()
            let stale = held.select(action.id, search: "")
            #expect(!stale && sample.form.selectionIssue != nil)
            let saved = await sample.form.save()
            #expect(saved == nil && sample.form.selectedMovie?.movieId == action.id)
            #expect(try f.currentPlanningEvent().suggestedMovie == f.event.suggestedMovie)
            let restored = sample.snapshot().select(action.id, search: "")
            #expect(restored && sample.form.selectionIssue == nil && sample.form.canSave)
        }
    }
}
