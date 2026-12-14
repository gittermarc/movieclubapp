import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieJournalBaselineTests {
    @Test(arguments: [false, true])
    func emptyJournalPreservesBothListsInOrder(hasFile: Bool) throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "empty-film-journal"
        let watched = [Movie(title: "Ohne Datum", year: "2016"),
                       Movie(title: "Datiert", year: "2015", watchedDate: Date(timeIntervalSince1970: 1_700_000_000))]
        let backlog = [Movie(title: "Zweiter", year: "2021"), Movie(title: "Erster", year: "2019")]
        try fixture.seed(groupID: group, watched: watched, backlog: backlog)
        let url = fixture.movieJournalURL(group)
        let empty = Data("[ ]".utf8)
        if hasFile { try empty.write(to: url) }

        let store = fixture.makeStore(groupID: group)
        #expect(store.cacheLoadErrors.isEmpty)
        #expect(store.movies == watched)
        #expect(store.backlogMovies == backlog)
        if hasFile {
            let original = try Data(contentsOf: url)
            #expect(original == empty)
        } else {
            #expect(!FileManager.default.fileExists(atPath: url.path))
        }
    }

    @Test func damagedJournalStillBlocksStartupWithEmptyCaches() throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "truncated-film-journal"
        try fixture.seed(groupID: group, watched: [])
        let damaged = Data("[{".utf8)
        let url = fixture.movieJournalURL(group)
        try damaged.write(to: url)

        let store = fixture.makeStore(groupID: group)
        #expect(store.cacheLoadErrors[store.groupKey(group)] != nil)
        #expect(store.movieDirtyJournal.lastError(groupId: group) != nil)
        let preserved = try Data(contentsOf: url)
        #expect(preserved == damaged)
    }

    @Test func legacySavesInferBacklogAndReplayAlongsideDeletion() throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "legacy-film-journal"
        let old = Movie(title: "Frühere Fassung", year: "2001")
        var current = old
        current.title = "Fassung im Backlog"
        let other = Movie(title: "Weitere Änderung", year: "2002")
        var edited = other
        edited.year = "2003"
        let removed = Movie(title: "Entfernt", year: "2004")
        try fixture.seed(groupID: group, watched: [old, removed], backlog: [current, other, removed])
        let first = MovieCloudDirtyJournalEntry(movieId: old.id, operation: .save, token: UUID(),
            updatedAt: Date(timeIntervalSince1970: 1_700_000_000), isBacklog: nil, movie: nil)
        let second = MovieCloudDirtyJournalEntry(movieId: other.id, operation: .save, token: UUID(),
            updatedAt: first.updatedAt.addingTimeInterval(1), isBacklog: nil, movie: edited)
        let url = fixture.movieJournalURL(group)
        try JSONEncoder().encode([second, first]).write(to: url)
        let deletion = fixture.movieJournal.recordDelete(movieID: removed.id, groupId: group,
            updatedAt: second.updatedAt.addingTimeInterval(1))

        let store = fixture.makeStore(groupID: group)
        #expect(store.cacheLoadErrors.isEmpty)
        #expect(store.movies.isEmpty)
        #expect(store.backlogMovies == [current, edited])
        let pending = try store.movieDirtyJournal.entriesStrict(groupId: group)
        #expect(pending == [first, second, deletion])
    }

    @Test func legacySaveCannotResolveAgainstAnotherGroup() throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "legacy-origin"
        var foreign = Movie(title: "Anderer Club", year: "2026")
        foreign.groupId = "legacy-foreign"
        try fixture.seed(groupID: group, watched: [foreign])
        let entry = MovieCloudDirtyJournalEntry(movieId: foreign.id, operation: .save, token: UUID(),
            updatedAt: Date(timeIntervalSince1970: 1_700_000_000), isBacklog: false, movie: nil)
        try JSONEncoder().encode([entry]).write(to: fixture.movieJournalURL(group))

        let store = fixture.makeStore(groupID: group)
        #expect(store.cacheLoadErrors[store.groupKey(group)] != nil)
        #expect(store.movies.isEmpty)
        let preserved = try fixture.persistence.loadMoviesStrict(groupId: group)
        #expect(preserved == [foreign])
    }

    @Test func transferWithStaleBacklogKeepsTheAcknowledgedDestinationRating() async throws {
        try #require(!DataSafetyRuntime.allowsLiveServices)
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let first = fixture.makeStore()
        let result = await first.upsertRating(for: fixture.movie.id, rating: fixture.rating("Bestätigt"))
        #expect(result == .savedPendingSync)
        fixture.network.online = true
        try await fixture.flush(first)
        fixture.network.online = false
        #expect(first.pendingRatingChangesCount == 0)
        let watched = try fixture.persistence.loadMoviesStrict(groupId: nil)
        let confirmed = try #require(watched.first?.ratings.first)
        #expect(confirmed.comment == "Bestätigt")

        // Simulate a transfer whose watched cache was replaced before the old backlog disappeared.
        var transfer = fixture.movie
        transfer.title = "Übernommener Film"
        transfer.ratings = [fixture.rating("Veraltet")]
        let save = try first.movieDirtyJournal.recordSaveStrict(movie: transfer, isBacklog: false, groupId: nil)
        try fixture.persistence.saveBacklogMoviesImmediately([fixture.movie], groupId: nil)

        let restarted = fixture.makeStore()
        #expect(restarted.backlogMovies.isEmpty)
        transfer.ratings = [confirmed]
        #expect(restarted.movies == [transfer])
        #expect(restarted.pendingRatingChangesCount == 0)
        #expect(fixture.cloud.sent.count == 1)
        let pending = try restarted.movieDirtyJournal.entriesStrict(groupId: nil)
        #expect(pending == [save])
    }
}
