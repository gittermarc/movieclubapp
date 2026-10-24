import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightEditMovieSourceTests {
    @Test func catalogUsesTheExistingLegacyAssignmentAndExcludesForeignWatchedAndDuplicateIdentities() throws {
        var legacy = Movie(title: "Legacy", year: "2000")
        legacy.groupId = "  "
        var own = Movie(title: "Eigene Gruppe", year: "2001")
        own.groupId = CompletionTestData.group
        var foreign = Movie(title: "Fremd", year: "2002")
        foreign.groupId = "andere-gruppe"
        let duplicate = Movie(title: "Mehrdeutig", year: "2003")
        let values = MovieNightEditMovieCatalog.choices(backlog: [legacy, own, foreign, duplicate, duplicate],
            watched: [own], groupID: CompletionTestData.group)
        #expect(values.map(\.id) == [legacy.id])
    }

    @Test(arguments: [false, true])
    func missingOrWatchedHistoricalReferenceCanRemainWhileOnlyTheNoteChanges(watched: Bool) async throws {
        try await withMovieNightEditFixture { f in
            f.movies.backlogMovies = []
            if watched { f.movies.movies.append(f.backlog) }
            let movies = f.movies.movies
            let form = try f.editForm()
            #expect(form.historicalMovieNotice != nil)
            #expect(form.selectedMovie == f.event.suggestedMovie)
            form.edit { $0.note = "Alte Referenz bleibt" }
            #expect(form.canSave)
            _ = await form.save()
            let current = try f.currentPlanningEvent()
            #expect(form.isComplete && current.suggestedMovie == f.event.suggestedMovie)
            #expect(f.movies.movies == movies && f.movies.backlogMovies.isEmpty)
        }
    }

    @Test func selectedReplacementIsRecheckedAtSaveAndCannotReviveAfterRemovalAndReinsertion() async throws {
        try await withMovieNightEditFixture { f in
            var replacement = Movie(title: "Neuer Vorschlag", year: "2026")
            replacement.groupId = f.group
            f.movies.backlogMovies.append(replacement)
            let form = try f.editForm()
            form.select(MovieNightMovieRef(movie: replacement))
            #expect(form.canSave)
            f.movies.backlogMovies = [f.backlog]
            f.movies.backlogMovies.append(replacement)
            #expect(form.selectionIssue != nil && !form.canSave)
            form.select(MovieNightMovieRef(movie: replacement))
            #expect(form.canSave)
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let save = Task { await form.save() }
            try await dataSafetyEventually("Auswahl muss vor dem letzten Commit warten.") { gate.isHolding }
            f.movies.backlogMovies = [f.backlog]
            f.movies.movies.append(replacement)
            gate.release()
            let result = await save.value
            guard case .conflict? = result else { Issue.record("Gesehener Ersatz darf nicht neu ausgewählt werden."); return }
            #expect(form.selectedMovie?.movieId == replacement.id && !form.isComplete)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.isEmpty)
        }
    }

    @Test func legacyEmptyGroupReplacementUsesTheSameEligibilityAtTheAPIBoundary() async throws {
        try await withMovieNightEditFixture { f in
            var legacy = Movie(title: "Historischer Backlog", year: "1994")
            legacy.groupId = "  "
            f.movies.backlogMovies.append(legacy)
            let form = try f.editForm()
            #expect(form.choices.contains { $0.id == legacy.id })
            form.select(MovieNightMovieRef(movie: legacy))
            _ = await form.save()
            #expect(form.isComplete)
            #expect(try f.currentPlanningEvent().suggestedMovie?.movieId == legacy.id)
            #expect(f.movies.backlogMovies.contains { $0.id == legacy.id })
        }
    }
}
