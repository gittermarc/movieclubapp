import Foundation
import Testing
@testable import filmfreaks
internal import SwiftUI

@MainActor
struct MovieWatchedDateEditingTests {
    @Test func selectingCancellingSavingChangingAndRemovingKeepNilDistinctFromToday() throws {
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        fixture.activate(fixture.unknownID)
        let editor = fixture.editor
        let today = Date(timeIntervalSince1970: 1_790_000_000)
        let selected = Date(timeIntervalSince1970: 1_600_000_000)
        editor.beginDateSelection(for: editor.target, today: today)
        let cancelled = try #require(editor.dateSelection)
        #expect(cancelled.originalDate == nil)
        #expect(cancelled.proposedDate == today)
        #expect(fixture.binding(fixture.unknownID).wrappedValue.watchedDate == nil)
        #expect(try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil).isEmpty)
        editor.cancelDateSelection(cancelled.id)
        editor.confirmDateSelection(cancelled, date: selected)
        #expect(fixture.binding(fixture.unknownID).wrappedValue.watchedDate == nil)

        editor.beginDateSelection(for: editor.target, today: today)
        editor.confirmDateSelection(try #require(editor.dateSelection), date: selected)
        #expect(fixture.binding(fixture.unknownID).wrappedValue.watchedDate == selected)
        fixture.resources.persistence.flushPendingWritesForTesting()
        #expect(try fixture.resources.persistence.loadMoviesStrict(groupId: nil)
            .first { $0.id == fixture.unknownID }?.watchedDate == selected)
        editor.beginDateSelection(for: editor.target, today: today)
        let change = try #require(editor.dateSelection)
        #expect(change.proposedDate == selected)
        editor.confirmDateSelection(change, date: fixture.oldDate)
        #expect(fixture.binding(fixture.unknownID).wrappedValue.watchedDate == fixture.oldDate)
        fixture.resources.persistence.flushPendingWritesForTesting()
        #expect(try fixture.resources.persistence.loadMoviesStrict(groupId: nil)
            .first { $0.id == fixture.unknownID }?.watchedDate == fixture.oldDate)
        editor.removeDate(for: editor.target, expectedDate: fixture.oldDate)
        #expect(fixture.binding(fixture.unknownID).wrappedValue.watchedDate == nil)
        fixture.resources.persistence.flushPendingWritesForTesting()
        let saved = try fixture.resources.persistence.loadMoviesStrict(groupId: nil)
        #expect(saved.first { $0.id == fixture.unknownID }?.watchedDate == nil)
        let entry = try #require(fixture.store.movieDirtyJournal.entriesStrict(groupId: nil).first)
        #expect(entry.movie?.watchedDate == nil)
        #expect(entry.operation == .save)
        #expect(entry.isBacklog == false)
        #expect(fixture.transport.calls == 0)
    }

    @Test func cancellingOrConfirmingAnUnchangedKnownDateDoesNotQueueAMovieWrite() throws {
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        fixture.activate(fixture.knownID)
        let editor = fixture.editor
        editor.beginDateSelection(for: editor.target)
        let cancelled = try #require(editor.dateSelection)
        #expect(cancelled.proposedDate == fixture.oldDate)
        editor.cancelDateSelection(cancelled.id)
        #expect(fixture.binding(fixture.knownID).wrappedValue.watchedDate == fixture.oldDate)
        editor.beginDateSelection(for: editor.target)
        editor.confirmDateSelection(try #require(editor.dateSelection), date: fixture.oldDate)
        #expect(editor.dateSelection == nil)
        #expect(try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil).isEmpty)
        #expect(fixture.store.pendingCloudChangesCount == 0)
    }

    @Test func oldDateRequestsAndDismissBindingsCannotAffectNewerSelectionsOrDates() throws {
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        fixture.activate(fixture.knownID)
        let editor = fixture.editor
        editor.beginDateSelection(for: editor.target)
        let first = try #require(editor.dateSelection)
        let oldDismiss = editor.dateSelectionPresentation
        editor.beginDateSelection(for: editor.target)
        let second = try #require(editor.dateSelection)
        oldDismiss.wrappedValue = nil
        editor.confirmDateSelection(first, date: Date())
        #expect(editor.dateSelection?.id == second.id)
        #expect(fixture.binding(fixture.knownID).wrappedValue.watchedDate == fixture.oldDate)
        let refreshedDate = Date(timeIntervalSince1970: 1_600_000_000)
        fixture.store.movies[1].watchedDate = refreshedDate
        editor.confirmDateSelection(second, date: Date())
        editor.removeDate(for: editor.target, expectedDate: fixture.oldDate)
        #expect(fixture.binding(fixture.knownID).wrappedValue.watchedDate == refreshedDate)
        #expect(!editor.isCurrent(second))
    }

    @Test func confirmingUsesLatestFilmAndPreservesUnrelatedRefreshAndMenuEdits() throws {
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        fixture.activate(fixture.unknownID)
        let editor = fixture.editor
        let target = try #require(editor.target)
        editor.beginDateSelection(for: target)
        let request = try #require(editor.dateSelection)
        fixture.store.movies[0].title = "Nach Refresh"
        fixture.store.movies.reverse()
        editor.locationBinding(for: target).wrappedValue = "  Kino  "
        editor.suggestedByBinding(for: target).wrappedValue = "  Marc  "
        editor.confirmDateSelection(request, date: fixture.oldDate)
        let saved = fixture.binding(fixture.unknownID).wrappedValue
        #expect(saved.title == "Nach Refresh")
        #expect(saved.watchedLocation == "Kino")
        #expect(saved.suggestedBy == "Marc")
        #expect(saved.watchedDate == fixture.oldDate)
        #expect(fixture.binding(fixture.knownID).wrappedValue.watchedDate == fixture.oldDate)
    }

    @Test func backlogHasNoImplicitDateAndExplicitMarkWatchedStillDefaultsToToday() throws {
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        fixture.activate(fixture.backlogID, isBacklog: true)
        let editor = fixture.editor
        let target = try #require(editor.target)
        editor.beginDateSelection(for: target)
        #expect(editor.dateSelection == nil)
        editor.locationBinding(for: target).wrappedValue = "Kino"
        editor.suggestedByBinding(for: target).wrappedValue = "Marc"
        #expect(fixture.store.backlogMovies.first?.watchedLocation == nil)
        #expect(fixture.store.backlogMovies.first?.suggestedBy == "Marc")
        #expect(fixture.store.backlogMovies.first?.watchedDate == nil)
        let today = Date(timeIntervalSince1970: 1_790_000_000)
        #expect(editor.markAsWatched(for: target, today: today))
        #expect(fixture.store.backlogMovies.isEmpty)
        #expect(fixture.store.movies.first { $0.id == fixture.backlogID }?.watchedDate == today)
        #expect(!editor.markAsWatched(for: target, today: today))
    }

    @Test func quickAddOnlySuppliesDateWhenExplicitlyRequested() throws {
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        let unknown = Movie(title: "Explizit undatiert", year: "2026")
        let defaulted = Movie(title: "Heute gesehen", year: "2026")
        let dated = Movie(title: "Bekannt", year: "2010", watchedDate: fixture.oldDate)
        fixture.store.addMovie(unknown, to: .watched, selectedUser: nil, setsWatchedDateIfMissing: false)
        let before = Date()
        fixture.store.addMovie(defaulted, to: .watched, selectedUser: nil, setsWatchedDateIfMissing: true)
        let after = Date()
        fixture.store.addMovie(dated, to: .watched, selectedUser: nil, setsWatchedDateIfMissing: true)
        #expect(fixture.binding(unknown.id).wrappedValue.watchedDate == nil)
        let actual = try #require(fixture.binding(defaulted.id).wrappedValue.watchedDate)
        #expect(actual >= before && actual <= after)
        #expect(fixture.binding(dated.id).wrappedValue.watchedDate == fixture.oldDate)
    }
}
