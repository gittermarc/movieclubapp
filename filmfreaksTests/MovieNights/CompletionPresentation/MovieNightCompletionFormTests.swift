import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionFormTests {
    @Test func openingEditingAndAbandoningTheFormNeverWritesDomainData() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let before = try await f.local.loadConfirmed()
        let watched = try Data(contentsOf: f.persistence.fileURLForTesting(kind: .watchedMovies, groupId: f.group))
        let backlog = try Data(contentsOf: f.persistence.fileURLForTesting(kind: .backlogMovies, groupId: f.group))
        var form: MovieNightCompletionFormModel? = try .init(event: f.event, coordinator: f.coordinator)
        #expect(form?.draft.watchedDate == f.event.proposedStart)
        #expect(form?.draft.watchedDate != f.control.instant)
        #expect(form?.draft.choice == .movie(f.backlog.id))
        #expect(form?.hasChanges == false)
        form?.edit { $0.location = "Ein flüchtiger Ort"; $0.choice = .withoutMovie }
        #expect(form?.hasChanges == true)
        form = nil
        #expect(try f.journal.entries().isEmpty)
        #expect(try await f.local.loadConfirmed() == before)
        #expect(try Data(contentsOf: f.persistence.fileURLForTesting(kind: .watchedMovies, groupId: f.group)) == watched)
        #expect(try Data(contentsOf: f.persistence.fileURLForTesting(kind: .backlogMovies, groupId: f.group)) == backlog)
        #expect(f.movieTransport.batches.isEmpty)
        await f.cleanup()
    }

    @Test func explicitConfirmationUsesTheOriginalDateAndTheCurrentSuggestedMovie() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        #expect(form.selectedSource?.movie == f.backlog)
        form.edit { $0.location = "  Bei uns  " }
        await form.confirm()
        #expect(form.result?.isLocallyComplete == true)
        #expect(form.result?.operationID == form.operationID)
        var expected = f.backlog
        expected.watchedDate = f.event.proposedStart
        expected.watchedLocation = "Bei uns"
        #expect(f.movies.movies == [f.watched, expected])
        #expect(f.movies.backlogMovies.isEmpty)
        #expect(f.nights.events(for: f.group).first?.completion?.watchedDate == f.event.proposedStart)
        #expect(f.nights.events(for: f.group).first?.completion?.location == "Bei uns")
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        await f.cleanup()
    }

    @Test func missingReferenceRequiresANewExplicitChoiceWithoutReconstructingASnapshot() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        f.movies.backlogMovies = []
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        #expect(form.draft.choice == .unresolved)
        #expect(form.selectedSource == nil)
        #expect(form.selectionIssue?.contains("nicht mehr") == true)
        #expect(!form.canConfirm)
        await form.confirm()
        #expect(try f.journal.entries().isEmpty)
        form.edit { $0.choice = .withoutMovie }
        #expect(form.canConfirm)
        await form.confirm()
        #expect(form.result?.isLocallyComplete == true)
        #expect(f.nights.events(for: f.group).first?.completion?.actualMovie == nil)
        #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies.isEmpty)
        await f.cleanup()
    }

    @Test func choosingAWatchedFilmKeepsEveryExistingPersonalFieldAndContribution() async throws {
        let f = try CompletionWorkflowFixture(watchedDate: nil)
        try await f.seed()
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        form.edit { $0.choice = .movie(f.watched.id); $0.location = "Nur für den Abend" }
        #expect(form.selectedSource?.isBacklog == false)
        await form.confirm()
        #expect(form.result?.isLocallyComplete == true)
        #expect(f.movies.movies == [f.watched])
        #expect(f.movies.backlogMovies == [f.backlog])
        #expect(f.nights.events(for: f.group).first?.completion?.actualMovie?.movieId == f.watched.id)
        #expect(f.nights.events(for: f.group).first?.completion?.location == "Nur für den Abend")
        await f.cleanup()
    }

    @Test func anExplicitDifferentBacklogFilmIsTransferredInsteadOfTheSuggestion() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        var alternative = Movie(title: "Der andere Film", year: "2020")
        alternative.groupId = f.group
        f.movies.backlogMovies.append(alternative)
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        form.edit { $0.choice = .movie(alternative.id) }
        await form.confirm()
        #expect(form.result?.isLocallyComplete == true)
        #expect(f.movies.backlogMovies == [f.backlog])
        alternative.watchedDate = f.event.proposedStart
        #expect(f.movies.movies == [f.watched, alternative])
        #expect(f.nights.events(for: f.group).first?.suggestedMovie == f.event.suggestedMovie)
        #expect(f.nights.events(for: f.group).first?.completion?.actualMovie?.movieId == alternative.id)
        await f.cleanup()
    }
}
