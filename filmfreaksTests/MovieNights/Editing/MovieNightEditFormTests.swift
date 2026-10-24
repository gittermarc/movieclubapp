import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightEditFormTests {
    @Test func openingNoopAndAbandoningHaveNoDomainQueueOrFileEffects() async throws {
        try await withMovieNightEditFixture { f in
            let before = try await f.local.loadConfirmed()
            let url = await f.local.fileURLForTesting()
            let bytes = try Data(contentsOf: url)
            let movies = f.movies.movies
            let backlog = f.movies.backlogMovies
            let form = try f.editForm()
            #expect(form.draft.start == f.event.proposedStart)
            #expect(form.draft.note == (f.event.note ?? ""))
            #expect(form.selectedMovie == f.event.suggestedMovie)
            #expect(!form.hasChanges && !form.canSave)
            let result = await form.save()
            #expect(result == nil)
            form.edit { $0.note = "Nur flüchtig" }
            #expect(form.hasChanges)
            form.edit { $0.note = f.event.note ?? "" }
            form.select(f.event.suggestedMovie)
            #expect(!form.hasChanges && !form.canSave)
            let after = try await f.local.loadConfirmed()
            #expect(after == before)
            #expect(try Data(contentsOf: url) == bytes)
            #expect(f.movies.movies == movies && f.movies.backlogMovies == backlog)
            #expect(try f.journal.entries().isEmpty)
            #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
            #expect(f.control.reached.isEmpty && f.movieTransport.batches.isEmpty)
        }
    }

    @Test func aHistoricalMovieDisappearingAfterOpeningIsExplainedWithoutDeletingItsReference() async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.editForm()
            #expect(form.historicalMovieNotice == nil)
            f.movies.backlogMovies = []
            #expect(form.historicalMovieNotice?.contains("nicht mehr") == true)
            form.edit { $0.note = "Nur Information ändern" }
            #expect(form.canSave)
            _ = await form.save()
            let current = try f.currentPlanningEvent()
            #expect(current.suggestedMovie == f.event.suggestedMovie)
            #expect(f.movies.backlogMovies.isEmpty)
        }
    }

    @Test func removingMovieAndNoteKeepsBoundAnswersAndDoesNotTouchWatchedData() async throws {
        try await withMovieNightEditFixture { f in
            var event = f.event
            event.note = "Notiz entfernen"
            try await f.seedEditEvent(event)
            _ = await f.nights.answer(try f.answerChange(.accepted), authority: f.planningAuthority())
            let response = try #require(f.nights.response(for: f.group, eventId: event.id, userId: f.member.id))
            let form = try f.editForm()
            form.select(nil)
            form.edit { $0.note = ""; $0.removesNote = true }
            let result = await form.save()
            #expect(result == form.outcome && form.isComplete)
            let current = try f.currentPlanningEvent()
            #expect(current.note == nil && current.suggestedMovie == nil)
            #expect(current.proposedStart == event.proposedStart)
            let projection = MovieNightEffectiveResponses.project(event: current, response: response)
            #expect(projection.decision == .accepted)
            #expect(f.nights.response(for: f.group, eventId: event.id, userId: f.member.id) == response)
            #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
            #expect(f.movies.movies.first?.watchedDate == nil)
        }
    }

    @Test func moveReopensAllAnswersIncludingTheEditorAndWritesOneDetailedActivity() async throws {
        try await withMovieNightEditFixture { f in
            _ = await f.nights.answer(try f.answerChange(.accepted), authority: f.planningAuthority())
            let responses = f.nights.responsesByGroup
            let form = try f.editForm()
            form.edit { $0.start = f.event.proposedStart.addingTimeInterval(86_400) }
            _ = await form.save()
            #expect(form.isComplete)
            let current = try f.currentPlanningEvent()
            #expect(current.status == .open)
            let response = f.nights.response(for: f.group, eventId: current.id, userId: f.member.id)
            let effective = MovieNightEffectiveResponses.project(event: current, response: response)
            #expect(effective.validity == .needsAnswer && effective.decision == .pending)
            #expect(f.nights.responsesByGroup == responses)
            let operationID = try #require(form.submission?.operationID)
            let activities = MovieNightEditActivityTestLookup.activities(for: operationID,
                in: f.nights.activityEvents(for: f.group))
            let activity = try #require(activities.first)
            #expect(activity.editDetails?.previousStartMilliseconds == (try MovieNightTermIdentity.milliseconds(f.event.proposedStart)))
            #expect(activity.editDetails?.newStartMilliseconds == (try MovieNightTermIdentity.milliseconds(current.proposedStart)))
            #expect(activity.editSummary()?.contains("erneut antworten") == true)
            #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
            #expect(try f.journal.entries().isEmpty)
        }
    }

    @Test func alreadyStartedEvenPastCorrectionsAreLegalWithoutACompletion() async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.editForm()
            form.edit { $0.start = f.event.proposedStart.addingTimeInterval(-86_400) }
            #expect(form.canSave)
            _ = await form.save()
            let current = try f.currentPlanningEvent()
            #expect(form.isComplete && current.completionPayload == nil)
            #expect(current.proposedStart < f.control.instant)
            #expect(f.movies.movies.first?.watchedDate == nil)
        }
    }
}
