import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieCacheRecoveryStoreTests {
    @Test func fullReadOfPartialCacheNeedsExplicitAdoptionAndSurvivesRestart() async throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "partial-cache"
        let cached = Movie(title: "Bereits vorhanden", year: "2024")
        let missing = Movie(title: "Unverändert in der Cloud", year: "2025")
        let member = User(name: "Isoliertes Mitglied")
        try fixture.seed(groupID: group, watched: [cached], users: [member])
        let mutation = fixture.ratingMutation(movieID: missing.id, groupID: group, comment: "Vollständige Rezension")
        fixture.loader.entries = [
            CloudMovieEntry(movie: cached, isBacklog: false), CloudMovieEntry(movie: missing, isBacklog: true)
        ]
        fixture.loader.ratingsByMovieID = [missing.id: [try #require(mutation.rating)]]
        let store = fixture.makeStore(groupID: group)
        let watchedBefore = try fixture.bytes(kind: .watchedMovies, groupID: group)
        let backlogBefore = try fixture.bytes(kind: .backlogMovies, groupID: group)
        let tokenBefore = fixture.suite.defaults.data(forKey: CacheRecoveryTestLoader.tokenKey(group))
        let unrelated = Data("fremder unveränderter Wert".utf8)
        fixture.suite.defaults.set(unrelated, forKey: "unrelated.preference")

        await store.prepareMovieCacheRecovery()

        let preview: MovieCacheRecoveryPreview
        if case .ready(let value) = store.movieCacheRecoveryState { preview = value }
        else { Issue.record("Ein vollständiger Abruf muss zuerst eine Vorschau anbieten."); return }
        #expect(preview.watchedCount == 1)
        #expect(preview.backlogCount == 1)
        #expect(preview.ratingCount == 1)
        #expect(store.movies == [cached])
        #expect(store.backlogMovies.isEmpty)
        #expect(try fixture.bytes(kind: .watchedMovies, groupID: group) == watchedBefore)
        #expect(try fixture.bytes(kind: .backlogMovies, groupID: group) == backlogBefore)
        #expect(fixture.suite.defaults.data(forKey: CacheRecoveryTestLoader.tokenKey(group)) == tokenBefore)
        #expect(fixture.loader.committedGroups.isEmpty)

        store.applyMovieCacheRecovery()

        guard case .completed(let backup) = store.movieCacheRecoveryState else {
            Issue.record("Die ausdrückliche Übernahme muss erfolgreich abschließen."); return
        }
        #expect(try Data(contentsOf: backup.appendingPathComponent("original/movies_watched.json")) == watchedBefore)
        #expect(try Data(contentsOf: backup.appendingPathComponent("original/movies_backlog.json")) == backlogBefore)
        #expect(fixture.loader.committedGroups == [group])
        #expect(fixture.suite.defaults.data(forKey: CacheRecoveryTestLoader.tokenKey(group)) != tokenBefore)
        #expect(fixture.suite.defaults.data(forKey: "unrelated.preference") == unrelated)
        #expect(fixture.persistence.loadUsers(groupId: group) == [member])
        let restarted = fixture.makeStore(groupID: group)
        #expect(restarted.movies == [cached])
        #expect(restarted.backlogMovies.map(\.id) == [missing.id])
        #expect(restarted.backlogMovies.first?.ratings.first?.comment == "Vollständige Rezension")
        #expect(fixture.persistence.loadUsers(groupId: group) == [member])
    }

    @Test func successfulEmptyFullReadDoesNotMergeOldCacheBackIn() async throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "empty-cloud"
        try fixture.seed(groupID: group, watched: [Movie(title: "Nur noch lokal", year: "2025")])
        let store = fixture.makeStore(groupID: group)
        await store.prepareMovieCacheRecovery()
        store.applyMovieCacheRecovery()

        #expect(store.movies.isEmpty)
        #expect(store.backlogMovies.isEmpty)
        #expect(fixture.loader.committedGroups == [group])
        #expect(try fixture.persistence.loadMoviesStrict(groupId: group).isEmpty)
        #expect(fixture.makeStore(groupID: group).movies.isEmpty)
    }

    @Test(arguments: [false, true])
    func delayedFullReadCannotAdoptAcrossGroupActivation(returnToOriginal: Bool) async throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let sharedID = UUID()
        let original = Movie(id: sharedID, title: "Gruppe A", year: "2024")
        let other = Movie(id: sharedID, title: "Gruppe B", year: "2025")
        try fixture.seed(groupID: "a", watched: [original])
        try fixture.seed(groupID: "b", watched: [other])
        let store = fixture.makeStore(groupID: "a")
        let originalActivation = store.ratingWriteContext
        fixture.loader.holdRead = true
        fixture.loader.entries = [CloudMovieEntry(movie: Movie(id: sharedID, title: "Veraltetes A", year: "2020"), isBacklog: false)]
        var finished = false
        let task = Task {
            await store.prepareMovieCacheRecovery()
            finished = true
        }
        defer { task.cancel() }
        try await fixture.loader.waitForRequest()
        store.activateGroup(id: "b", name: "B", refresh: false)
        if returnToOriginal { store.activateGroup(id: "a", name: "A", refresh: false) }
        fixture.loader.completeRead()
        try await dataSafetyEventually("The stale recovery request did not finish after its read was released.") { finished }
        await task.value
        store.applyMovieCacheRecovery()

        #expect(store.ratingWriteContext != originalActivation)
        #expect(store.movies == (returnToOriginal ? [original] : [other]))
        #expect(!store.isRepairingMovieCache)
        #expect(fixture.loader.committedGroups.isEmpty)
        #expect(try fixture.persistence.loadMoviesStrict(groupId: "a") == [original])
        #expect(try fixture.persistence.loadMoviesStrict(groupId: "b") == [other])
    }

    @Test func cancelDuringReadNeverOffersOrCommitsTheLateResult() async throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "cancelled"
        let original = Movie(title: "Erhalten", year: "2025")
        try fixture.seed(groupID: group, watched: [original])
        let store = fixture.makeStore(groupID: group)
        let token = fixture.suite.defaults.data(forKey: CacheRecoveryTestLoader.tokenKey(group))
        fixture.loader.holdRead = true
        var finished = false
        let task = Task {
            await store.prepareMovieCacheRecovery()
            finished = true
        }
        defer { task.cancel() }
        try await fixture.loader.waitForRequest()
        store.cancelMovieCacheRecovery()
        fixture.loader.completeRead()
        try await dataSafetyEventually("The cancelled recovery request did not finish after its read was released.") { finished }
        await task.value
        store.applyMovieCacheRecovery()

        #expect(store.movieCacheRecoveryState == .idle)
        #expect(store.movies == [original])
        #expect(fixture.loader.committedGroups.isEmpty)
        #expect(fixture.suite.defaults.data(forKey: CacheRecoveryTestLoader.tokenKey(group)) == token)
        #expect(try fixture.persistence.loadMoviesStrict(groupId: group) == [original])
    }

    @Test func incompleteRatingsReadNeverChangesCacheOrCheckpoint() async throws {
        let fixture = try CacheRecoveryStoreFixture()
        defer { fixture.cleanup() }
        let group = "rating-read-failure"
        let original = Movie(title: "Original", year: "2025")
        try fixture.seed(groupID: group, watched: [original])
        let store = fixture.makeStore(groupID: group)
        let before = try fixture.bytes(kind: .watchedMovies, groupID: group)
        let token = fixture.suite.defaults.data(forKey: CacheRecoveryTestLoader.tokenKey(group))
        fixture.loader.readError = CacheRecoveryTestLoader.Failure.ratingsRead

        await store.prepareMovieCacheRecovery()
        store.applyMovieCacheRecovery()

        guard case .failed = store.movieCacheRecoveryState else {
            Issue.record("Ein Bewertungsfehler muss den gesamten Vollabruf verwerfen."); return
        }
        #expect(!store.isRepairingMovieCache)
        #expect(store.movies == [original])
        #expect(try fixture.bytes(kind: .watchedMovies, groupID: group) == before)
        #expect(fixture.suite.defaults.data(forKey: CacheRecoveryTestLoader.tokenKey(group)) == token)
        #expect(fixture.loader.committedGroups.isEmpty)
    }
}
