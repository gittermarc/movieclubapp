import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieWatchedDateContextTests {
    @Test(arguments: ["group-b", "default"])
    func anOpenSelectionAndOldMenusStayInvalidAfterAGroupRoundTrip(otherGroup: String) throws {
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        fixture.activate(fixture.unknownID)
        let editor = fixture.editor
        let original = try #require(editor.target)
        let location = editor.locationBinding(for: original)
        let suggestedBy = editor.suggestedByBinding(for: original)
        editor.beginDateSelection(for: original)
        let selection = try #require(editor.dateSelection)
        let before = fixture.store.movies
        fixture.store.persistence.flushPendingWritesForTesting()

        fixture.store.currentGroupId = otherGroup
        editor.confirmDateSelection(selection, date: fixture.oldDate)
        location.wrappedValue = "Falscher Ort"
        suggestedBy.wrappedValue = "Falsche Person"
        #expect(try fixture.store.movieDirtyJournal.entriesStrict(groupId: otherGroup).isEmpty)
        fixture.store.currentGroupId = nil
        // The real store changes activation synchronously, before any View observer.
        #expect(fixture.store.ratingWriteContext != original.context)
        editor.confirmDateSelection(selection, date: fixture.oldDate)
        location.wrappedValue = "Auch nach Rückkehr ungültig"
        suggestedBy.wrappedValue = "Auch nach Rückkehr ungültig"
        fixture.activate(fixture.unknownID)
        #expect(editor.target == nil)
        #expect(editor.dateSelection == nil)
        #expect(fixture.store.movies == before)
        #expect(try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil).isEmpty)
        #expect(fixture.store.pendingCloudChangesCount == 0)
    }

    @Test func filmRoundTripRejectsBindingsWithAnOldPresentationRevision() throws {
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        fixture.activate(fixture.unknownID)
        let editor = fixture.editor
        let original = try #require(editor.target)
        let location = editor.locationBinding(for: original)
        editor.beginDateSelection(for: original)
        let selection = try #require(editor.dateSelection)
        fixture.activate(fixture.knownID)
        fixture.activate(fixture.unknownID)
        #expect(editor.target?.revisionID != original.revisionID)
        location.wrappedValue = "Kino"
        editor.confirmDateSelection(selection, date: fixture.oldDate)
        #expect(fixture.store.movies[0].watchedDate == nil)
        #expect(fixture.store.movies[0].watchedLocation == "  Heimkino  ")
        #expect(fixture.store.movies[1].watchedDate == fixture.oldDate)
        #expect(try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil).isEmpty)
    }

    @Test func aBindingThatNowDescribesAnotherFilmCannotWriteEitherFilm() throws {
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        // Deliberately models a historical index-based parent Binding.
        let binding = Binding<Movie>(
            get: { fixture.store.movies[0] },
            set: { fixture.store.movies[0] = $0 }
        )
        fixture.editor.appear(movie: binding, isBacklog: false, store: fixture.store)
        let editor = fixture.editor
        let target = try #require(editor.target)
        editor.beginDateSelection(for: target)
        let selection = try #require(editor.dateSelection)
        fixture.store.movies.reverse()
        let afterReorder = fixture.store.movies
        editor.confirmDateSelection(selection, date: Date())
        editor.locationBinding(for: target).wrappedValue = "Kino"
        #expect(binding.wrappedValue.id == fixture.knownID)
        #expect(fixture.store.movies == afterReorder)
        #expect(fixture.binding(fixture.unknownID).wrappedValue.watchedDate == nil)
    }

    @Test func movingOutOfTheOriginalListInvalidatesAnOpenSelection() throws {
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        fixture.activate(fixture.unknownID)
        let editor = fixture.editor
        let target = try #require(editor.target)
        editor.beginDateSelection(for: target)
        let selection = try #require(editor.dateSelection)
        let moved = fixture.store.movies.remove(at: 0)
        fixture.store.backlogMovies.append(moved)
        let pending = try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil)
        editor.confirmDateSelection(selection, date: fixture.oldDate)
        editor.suggestedByBinding(for: target).wrappedValue = "Alte Auswahl"
        #expect(fixture.store.backlogMovies.last?.watchedDate == nil)
        #expect(fixture.store.backlogMovies.last?.suggestedBy == moved.suggestedBy)
        #expect(try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil) == pending)
    }
}
