import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieCacheRecoveryIntentTests {
    @Test func pendingMovieSaveDeleteRatingAndDraftSurviveAdoptionVerbatim() async throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "pending-intentions"
        let kept = Movie(title: "Cloud-Film", year: "2024")
        let removed = Movie(title: "Ausdrücklich entfernt", year: "2025")
        let local = Movie(title: "Noch nicht hochgeladen", year: "2026")
        try fixture.seed(groupID: group, watched: [kept, removed])
        try fixture.movieJournal.recordSaveStrict(movie: local, isBacklog: true, groupId: group)
        try fixture.movieJournal.recordDeleteStrict(movieID: removed.id, groupId: group)
        let rating = fixture.ratingMutation(movieID: kept.id, groupID: group, comment: "Lokale Bewertung bleibt")
        let absentRating = fixture.ratingMutation(movieID: UUID(), groupID: group, comment: "Entfernter Film bleibt entfernt")
        try fixture.ratingJournal.upsert(RatingJournalEntry(mutation: rating))
        try fixture.ratingJournal.upsert(RatingJournalEntry(mutation: absentRating))
        let draftURL = GroupScopedStorage.groupDirectoryURL(root: fixture.directory.url, groupId: group)
            .appendingPathComponent("rating_drafts/unveränderter-entwurf.json")
        try FileManager.default.createDirectory(at: draftURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let draftBytes = Data("gesicherter unveröffentlichter Bewertungsentwurf".utf8)
        try draftBytes.write(to: draftURL)
        fixture.loader.entries = [
            CloudMovieEntry(movie: kept, isBacklog: false), CloudMovieEntry(movie: removed, isBacklog: false)
        ]
        let store = fixture.makeStore(groupID: group)
        let movieJournalBefore = try Data(contentsOf: fixture.movieJournalURL(group))
        let ratingJournalBefore = try Data(contentsOf: fixture.ratingJournal.journalURL(groupId: group))

        await store.prepareMovieCacheRecovery()
        store.applyMovieCacheRecovery()

        #expect(store.movies.map(\.id) == [kept.id])
        #expect(store.movies.first?.ratings.first?.comment == "Lokale Bewertung bleibt")
        #expect(store.backlogMovies.map(\.id) == [local.id])
        #expect(!store.movies.contains { $0.id == absentRating.key.movieId })
        #expect(try Data(contentsOf: fixture.movieJournalURL(group)) == movieJournalBefore)
        #expect(try Data(contentsOf: fixture.ratingJournal.journalURL(groupId: group)) == ratingJournalBefore)
        #expect(try Data(contentsOf: draftURL) == draftBytes)
        #expect(fixture.loader.committedGroups == [group])
        let restarted = fixture.makeStore(groupID: group)
        #expect(restarted.movies.map(\.id) == [kept.id])
        #expect(restarted.movies.first?.ratings.first?.comment == "Lokale Bewertung bleibt")
        #expect(restarted.backlogMovies.map(\.id) == [local.id])
    }

    @Test func acknowledgementsDuringSuspendedReadCannotUndoCapturedIntentions() async throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "ack-during-full-read"
        let rated = Movie(title: "Bewerteter Film", year: "2024")
        let deleted = Movie(title: "Lokal gelöscht", year: "2025")
        let saved = Movie(title: "Lokale neue Fassung", year: "2026")
        try fixture.seed(groupID: group, watched: [rated, deleted])
        let save = try fixture.movieJournal.recordSaveStrict(movie: saved, isBacklog: true, groupId: group)
        let deletion = try fixture.movieJournal.recordDeleteStrict(movieID: deleted.id, groupId: group)
        let rating = fixture.ratingMutation(movieID: rated.id, groupID: group, comment: "Während Abruf bestätigt")
        try fixture.ratingJournal.upsert(RatingJournalEntry(mutation: rating))
        fixture.loader.entries = [
            CloudMovieEntry(movie: rated, isBacklog: false), CloudMovieEntry(movie: deleted, isBacklog: false)
        ]
        fixture.loader.holdRead = true
        let store = fixture.makeStore(groupID: group)
        var finished = false
        let task = Task {
            await store.prepareMovieCacheRecovery()
            finished = true
        }
        defer { task.cancel() }
        try await fixture.loader.waitForRequest()

        // Retire precisely the IDs/tokens an in-flight successful writer ACKs.
        // The full snapshot was started before those writes became visible.
        try fixture.movieJournal.removeStrict(movieID: saved.id, matchingToken: save.token, groupId: group)
        try fixture.movieJournal.removeStrict(movieID: deleted.id, matchingToken: deletion.token, groupId: group)
        #expect(try fixture.ratingJournal.remove(key: rating.key, matchingMutationID: rating.id))
        fixture.loader.completeRead()
        try await dataSafetyEventually("The recovery request did not finish after its held snapshot was released.") { finished }
        await task.value
        store.applyMovieCacheRecovery()

        #expect(store.movies.map(\.id) == [rated.id])
        #expect(store.movies.first?.ratings.first?.comment == "Während Abruf bestätigt")
        #expect(store.backlogMovies.map(\.id) == [saved.id])
        #expect(try fixture.movieJournal.entriesStrict(groupId: group).isEmpty)
        #expect(try fixture.ratingJournal.entries(groupId: group).isEmpty)
        let restarted = fixture.makeStore(groupID: group)
        #expect(restarted.movies.map(\.id) == [rated.id])
        #expect(restarted.movies.first?.ratings.first?.comment == "Während Abruf bestätigt")
        #expect(restarted.backlogMovies.map(\.id) == [saved.id])
    }

    @Test func editsAcceptedDuringRepairRemainProtectedWhenTheSnapshotIsAdopted() async throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "edits-during-repair"
        let original = Movie(title: "Ursprünglich", year: "2025")
        let added = Movie(title: "Während Vorschau ergänzt", year: "2026")
        try fixture.seed(groupID: group, watched: [original])
        fixture.loader.entries = [CloudMovieEntry(movie: original, isBacklog: false)]
        let store = fixture.makeStore(groupID: group)
        await store.prepareMovieCacheRecovery()
        store.movies = []
        store.backlogMovies = [added]
        fixture.persistence.flushPendingWritesForTesting()

        #expect(store.movies.isEmpty)
        #expect(store.backlogMovies == [added])
        #expect(try fixture.persistence.loadMoviesStrict(groupId: group).isEmpty)
        #expect(try fixture.persistence.loadBacklogMoviesStrict(groupId: group) == [added])
        store.applyMovieCacheRecovery()
        #expect(store.movies.isEmpty)
        #expect(store.backlogMovies == [added])
        #expect(try fixture.persistence.loadMoviesStrict(groupId: group).isEmpty)
        #expect(try fixture.persistence.loadBacklogMoviesStrict(groupId: group) == [added])
        #expect(fixture.makeStore(groupID: group).backlogMovies == [added])
    }
}
