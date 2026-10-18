import Foundation
import Testing
@testable import filmfreaks

@MainActor
private final class HeldMovieBatchWriter: MovieCloudBatchWriting {
    struct Batch {
        let groupId: String?
        let saves: [Movie]
        let deleted: [UUID]
    }
    var hold = false
    private(set) var batches: [Batch] = []
    private var continuation: CheckedContinuation<Void, Never>?

    func modifyBatch(saveItems: [(Movie, Bool)], deleteIDs: [UUID], groupIdForDeletes: String?) async throws {
        batches.append(Batch(groupId: groupIdForDeletes, saves: saveItems.map { $0.0 }, deleted: deleteIDs))
        if hold { await withCheckedContinuation { continuation = $0 } }
    }

    func finish() {
        hold = false
        let waiting = continuation
        continuation = nil
        waiting?.resume()
    }
}

@MainActor
private final class MovieQueueContext {
    var value = MovieRatingWriteContext(groupId: "group-a", activationID: UUID())
    var successes: [String?] = []
    var failures = 0
    func activate(_ groupId: String) { value = MovieRatingWriteContext(groupId: groupId, activationID: UUID()) }
}

@MainActor
private final class HeldMovieDebounce {
    private(set) var requests = 0
    private(set) var returned = 0
    private var waiters: [CheckedContinuation<Void, Never>] = []
    func wait() async {
        requests += 1
        await withCheckedContinuation { waiters.append($0) }
        returned += 1
    }
    func releaseFirst() { if !waiters.isEmpty { waiters.removeFirst().resume() } }
    func releaseAll() { while !waiters.isEmpty { releaseFirst() } }
}

@MainActor
struct MovieContextSafetyTests {
    private func queue(
        _ transport: HeldMovieBatchWriter, context: MovieQueueContext, journal: MovieCloudDirtyJournal
    ) -> MovieCloudSyncCoordinator {
        MovieCloudSyncCoordinator(
            cloudStore: transport, debounce: 600, contextProvider: { context.value },
            beginSync: {}, endSync: {}, networkIsAvailable: { true },
            pendingCountDidChange: { _, _ in }, batchDidSucceed: { context.successes.append($0) },
            batchDidFail: { _, _ in context.failures += 1 }, dirtyJournal: journal
        )
    }

    @Test func aCancelledNoncooperativeDebounceCannotFlushTheNewerRequestEarly() async throws {
        let directory = try TemporaryDirectory()
        let journal = MovieCloudDirtyJournal(rootURL: directory.url)
        let transport = HeldMovieBatchWriter()
        let context = MovieQueueContext()
        let clock = HeldMovieDebounce()
        let coordinator = MovieCloudSyncCoordinator(
            cloudStore: transport, contextProvider: { context.value }, beginSync: {}, endSync: {},
            networkIsAvailable: { true }, pendingCountDidChange: { _, _ in },
            batchDidSucceed: { _ in }, batchDidFail: { _, _ in }, dirtyJournal: journal,
            waitForDebounce: { _ in await clock.wait() }
        )
        defer { coordinator.pause(); clock.releaseAll() }
        coordinator.queueDelete(movieID: UUID())
        try await ratingCoordinatorEventually { clock.requests == 1 }
        coordinator.queueDelete(movieID: UUID())
        try await ratingCoordinatorEventually { clock.requests == 2 }
        clock.releaseFirst()
        try await ratingCoordinatorEventually { clock.returned == 1 }
        #expect(transport.batches.isEmpty)
        clock.releaseFirst()
        try await ratingCoordinatorEventually { transport.batches.count == 1 }
        #expect(transport.batches.first?.deleted.count == 2)
    }

    @Test func sameMovieIDInTwoGroupsRetainsBothOriginalDeleteRoutes() async throws {
        let directory = try TemporaryDirectory()
        let journal = MovieCloudDirtyJournal(rootURL: directory.url)
        let transport = HeldMovieBatchWriter()
        let context = MovieQueueContext()
        let coordinator = queue(transport, context: context, journal: journal)
        defer { coordinator.pause() }
        let movieID = UUID()
        coordinator.queueDelete(movieID: movieID)
        context.activate("group-b")
        coordinator.queueDelete(movieID: movieID)

        await coordinator.flushNow()

        #expect(transport.batches.count == 2)
        #expect(transport.batches.map(\.groupId) == ["group-a", "group-b"])
        #expect(transport.batches.allSatisfy { $0.deleted == [movieID] })
        #expect(try journal.entriesStrict(groupId: "group-a").isEmpty)
        #expect(try journal.entriesStrict(groupId: "group-b").isEmpty)
        #expect(context.successes == ["group-b"])
    }

    @Test func lateAcknowledgementFromEarlierActivationCannotClearNewerSameIDIntention() async throws {
        let directory = try TemporaryDirectory()
        let journal = MovieCloudDirtyJournal(rootURL: directory.url)
        let transport = HeldMovieBatchWriter()
        let context = MovieQueueContext()
        let coordinator = queue(transport, context: context, journal: journal)
        defer { coordinator.pause(); transport.finish() }
        let movieID = UUID()
        coordinator.queueDelete(movieID: movieID)
        transport.hold = true
        let firstFlush = Task { await coordinator.flushNow() }
        try await ratingCoordinatorEventually { transport.batches.count == 1 }
        context.activate("group-b")
        context.activate("group-a")
        let newer = Movie(id: movieID, title: "Neuere Fassung", year: "2001")
        coordinator.queueSave(movie: newer, isBacklog: true)
        let newerToken = try #require(journal.entriesStrict(groupId: "group-a").first).token
        transport.finish()
        await firstFlush.value

        let surviving = try #require(journal.entriesStrict(groupId: "group-a").first)
        #expect(surviving.token == newerToken)
        #expect(surviving.movie?.title == "Neuere Fassung")
        #expect(context.successes.isEmpty)
        await coordinator.flushNow()
        #expect(transport.batches.last?.saves.first?.groupId == "group-a")
        #expect(try journal.entriesStrict(groupId: "group-a").isEmpty)
    }

    @Test func recoveryPauseDrainsAnAlreadyRunningBatchAndPreventsTheNextOne() async throws {
        let directory = try TemporaryDirectory()
        let journal = MovieCloudDirtyJournal(rootURL: directory.url)
        let transport = HeldMovieBatchWriter()
        let context = MovieQueueContext()
        let coordinator = queue(transport, context: context, journal: journal)
        defer { coordinator.pause(); transport.finish() }
        coordinator.queueDelete(movieID: UUID())
        transport.hold = true
        let upload = Task { await coordinator.flushNow() }
        try await ratingCoordinatorEventually { transport.batches.count == 1 }
        coordinator.pause()
        let drain = Task { await coordinator.pauseAndDrain() }
        let secondID = UUID()
        coordinator.queueDelete(movieID: secondID)
        await coordinator.flushNow()
        #expect(transport.batches.count == 1)
        transport.finish()
        await upload.value
        await drain.value
        await coordinator.flushNow()
        #expect(transport.batches.count == 1)
        #expect(try journal.entriesStrict(groupId: "group-a").map(\.movieId) == [secondID])
    }

    @Test func supersededDeleteInALaterGroupIsNeverSentAfterAnEarlierBatchWaits() async throws {
        let directory = try TemporaryDirectory()
        let journal = MovieCloudDirtyJournal(rootURL: directory.url)
        let transport = HeldMovieBatchWriter()
        let context = MovieQueueContext()
        let coordinator = queue(transport, context: context, journal: journal)
        defer { coordinator.pause(); transport.finish() }
        coordinator.queueDelete(movieID: UUID())
        context.activate("group-b")
        let movieID = UUID()
        coordinator.queueDelete(movieID: movieID)
        transport.hold = true
        let upload = Task { await coordinator.flushNow() }
        try await ratingCoordinatorEventually { transport.batches.count == 1 }
        coordinator.queueSave(movie: Movie(id: movieID, title: "Bleibt erhalten", year: "2004"), isBacklog: false)
        transport.finish()
        await upload.value
        #expect(transport.batches.count == 1)
        await coordinator.flushNow()
        #expect(transport.batches.count == 2)
        #expect(transport.batches.last?.groupId == "group-b")
        #expect(transport.batches.last?.deleted.isEmpty == true)
        #expect(transport.batches.last?.saves.map(\.id) == [movieID])
    }

    @Test func damagedJournalBlocksCloudDeleteAndPreservesTheOriginalBytes() async throws {
        let directory = try TemporaryDirectory()
        let journal = MovieCloudDirtyJournal(rootURL: directory.url)
        let transport = HeldMovieBatchWriter()
        let context = MovieQueueContext()
        let coordinator = queue(transport, context: context, journal: journal)
        defer { coordinator.pause() }
        let url = GroupScopedStorage.movieCloudDirtyJournalURL(root: directory.url, groupId: "group-a")
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let damaged = Data("unfinished-journal".utf8)
        try damaged.write(to: url)
        coordinator.queueDelete(movieID: UUID())
        await coordinator.flushNow()
        #expect(transport.batches.isEmpty)
        #expect(context.failures == 1)
        #expect(try Data(contentsOf: url) == damaged)
        #expect(journal.lastError(groupId: "group-a") != nil)
    }

    @Test func directActivationLoadsTheMatchingCacheAndReturningRotatesTheActivation() throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "group-a")
        defer { fixture.cleanup() }
        let other = Movie(title: "Andere Gruppe", year: "2002")
        try fixture.persistence.saveMoviesImmediately([other], groupId: "group-b")
        try fixture.persistence.saveBacklogMoviesImmediately([], groupId: "group-b")
        let store = fixture.makeStore(useCloud: false)
        let first = store.ratingWriteContext
        store.currentGroupId = "group-b"
        #expect(store.movies.map(\.id) == [other.id])
        store.currentGroupId = "group-a"
        #expect(store.movies.map(\.id) == [fixture.movie.id])
        #expect(store.ratingWriteContext != first)
    }

    @Test func corruptOneListCannotOverwriteEitherOriginalListThroughOrdinaryMutation() throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let watchedURL = fixture.persistence.fileURLForTesting(kind: .watchedMovies, groupId: nil)
        let backlogURL = fixture.persistence.fileURLForTesting(kind: .backlogMovies, groupId: nil)
        let originalWatched = try Data(contentsOf: watchedURL)
        let damaged = Data("damaged-cache".utf8)
        try damaged.write(to: backlogURL)
        let store = fixture.makeStore(useCloud: false)
        store.movies = []
        store.backlogMovies = [Movie(title: "Wird abgewiesen", year: "2003")]
        fixture.persistence.flushPendingWritesForTesting()
        #expect(try Data(contentsOf: watchedURL) == originalWatched)
        #expect(try Data(contentsOf: backlogURL) == damaged)
        #expect(store.lastCloudSyncError != nil)
    }

    @Test func preexistingDeleteAcknowledgedDuringFetchStillWinsOverTheOlderSnapshot() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        let entry = try store.movieDirtyJournal.recordDeleteStrict(movieID: fixture.movie.id, groupId: nil)
        fixture.loader.holdMovies = true
        let refresh = Task { await store.loadFromCloud() }
        try await ratingCoordinatorEventually { fixture.loader.requestedGroups.count == 1 }
        try store.movieDirtyJournal.removeStrict(movieID: fixture.movie.id, matchingToken: entry.token, groupId: nil)
        fixture.loader.finishMovies(fixture.loader.movieSnapshot)
        await refresh.value
        #expect(store.movies.isEmpty)
        #expect(store.backlogMovies.isEmpty)
        #expect(fixture.makeStore().movies.isEmpty)
    }

    @Test func ratingAcknowledgementAfterLeavingAndReturningPreservesNewMetadataAndNewerRating() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        _ = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Vor dem Gruppenwechsel"))
        let first = try fixture.mutation(store)
        fixture.cloud.hold = true
        fixture.network.online = true
        let ratingCoordinator = try fixture.coordinator(store)
        let upload = Task { await ratingCoordinator.flushNow() }
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 1 }
        store.joinGroup(withInviteCode: "group-b")
        store.activateLocalGroup()
        store.movies[0].title = "Metadaten der neuen Aktivierung"
        fixture.clock.advance(by: 1)
        _ = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Neuere Bewertung"))
        let newer = try fixture.mutation(store)

        fixture.cloud.finish(first, with: .success(.applied(serverRating: first.rating)))
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 2 }
        #expect(store.movies.first?.title == "Metadaten der neuen Aktivierung")
        #expect(fixture.comment(in: store) == "Neuere Bewertung")
        fixture.cloud.finish(newer, with: .success(.applied(serverRating: newer.rating)))
        await upload.value
        let durable = try fixture.persistence.loadMoviesStrict(groupId: nil)
        #expect(durable.first?.title == "Metadaten der neuen Aktivierung")
        #expect(durable.first?.ratings.first?.comment == "Neuere Bewertung")
    }

    @Test func previousActivationRatingAcknowledgementOnlyUpdatesItsDurableCacheAndNotTheReactivatedUI() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let previousSync = Date(timeIntervalSince1970: 100)
        fixture.defaults.set(previousSync, forKey: GroupScopedStorage.UserDefaultsKey.movieStoreSyncMeta(groupId: nil, suffix: "lastSyncAt"))
        let store = fixture.makeStore()
        _ = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Vor dem Wechsel angenommen"))
        let original = try fixture.mutation(store)
        fixture.cloud.hold = true
        fixture.network.online = true
        let coordinator = try fixture.coordinator(store)
        let upload = Task { await coordinator.flushNow() }
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 1 }
        store.joinGroup(withInviteCode: "group-b")
        store.activateLocalGroup()
        let reactivatedContext = store.ratingWriteContext
        let visibleBefore = store.movies
        let syncDateBefore = store.lastCloudSyncAt
        var serverRating = try #require(original.rating)
        serverRating.comment = "Vom Server bestätigte Normalisierung"
        fixture.clock.advance(by: 60)
        serverRating.updatedAt = fixture.clock.now

        fixture.cloud.finish(original, with: .success(.applied(serverRating: serverRating)))
        await upload.value

        #expect(store.ratingWriteContext == reactivatedContext)
        #expect(store.movies == visibleBefore)
        #expect(store.lastCloudSyncAt == syncDateBefore)
        #expect(store.lastCloudSyncAt == previousSync)
        #expect(try fixture.persistence.loadMoviesStrict(groupId: nil).first?.ratings.first?.comment == serverRating.comment)
        #expect(fixture.makeStore().movies.first?.ratings.first?.comment == serverRating.comment)
    }

    @Test func failedWholeListJournalCommitCannotPartiallyAcceptItsSavesOrDeletes() async throws {
        let directory = try TemporaryDirectory()
        let journal = MovieCloudDirtyJournal(rootURL: directory.url)
        let transport = HeldMovieBatchWriter()
        let context = MovieQueueContext()
        let coordinator = queue(transport, context: context, journal: journal)
        defer { coordinator.pause() }
        let existing = Movie(title: "Bereits dauerhaft ausstehend", year: "2005")
        coordinator.queueSave(movie: existing, isBacklog: false)
        let journalURL = GroupScopedStorage.movieCloudDirtyJournalURL(root: directory.url, groupId: "group-a")
        let original = try Data(contentsOf: journalURL)
        let valid = Movie(title: "Darf nicht teilweise gespeichert werden", year: "2006")
        var unencodable = Movie(title: "Nicht kodierbar", year: "2007")
        unencodable.tmdbRating = .nan

        #expect(throws: EncodingError.self) {
            try coordinator.queueChanges(saves: [(valid, true), (unencodable, false)], deleteIDs: [existing.id])
        }

        #expect(try Data(contentsOf: journalURL) == original)
        await coordinator.flushNow()
        #expect(transport.batches.count == 1)
        #expect(transport.batches.first?.deleted.isEmpty == true)
        #expect(transport.batches.first?.saves.map(\.id) == [existing.id])
    }

    @Test func failedJournalCommitRollsBackTheArrayBeforePresenceOrDeferredCacheChanges() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "group-a")
        defer { fixture.cleanup() }
        let store = fixture.makeStore(useCloud: false)
        let transport = HeldMovieBatchWriter()
        let context = MovieQueueContext()
        let coordinator = queue(transport, context: context, journal: store.movieDirtyJournal)
        store.cloudSyncCoordinator = coordinator
        defer { coordinator.pause() }
        let watchedURL = fixture.persistence.fileURLForTesting(kind: .watchedMovies, groupId: "group-a")
        let originalBytes = try Data(contentsOf: watchedURL)
        let originalMovies = store.movies
        let originalRevision = store.moviePresenceMergeState.revision
        var unencodable = Movie(title: "Gesamte Änderung wird abgewiesen", year: "2008")
        unencodable.tmdbRating = .nan

        store.movies = [unencodable]
        fixture.persistence.flushPendingWritesForTesting()
        await coordinator.flushNow()

        #expect(store.movies == originalMovies)
        #expect(store.moviePresenceMergeState.revision == originalRevision)
        #expect(try Data(contentsOf: watchedURL) == originalBytes)
        #expect(try store.movieDirtyJournal.entriesStrict(groupId: "group-a").isEmpty)
        #expect(transport.batches.isEmpty)
        #expect(store.lastCloudSyncError != nil)
    }

    @Test(arguments: [false, true])
    func semanticallyInvalidJournalPreservesItsOriginalBytesAndBlocksReplacement(duplicateID: Bool) throws {
        let directory = try TemporaryDirectory()
        let journal = MovieCloudDirtyJournal(rootURL: directory.url)
        let first = Movie(title: "Ursprünglicher Film", year: "2009")
        let mismatched = Movie(title: "Abweichende Kennung", year: "2010")
        let entry = MovieCloudDirtyJournalEntry(
            movieId: first.id, operation: .save, token: UUID(), updatedAt: Date(),
            isBacklog: false, movie: duplicateID ? first : mismatched
        )
        let data = try JSONEncoder().encode(duplicateID ? [entry, entry] : [entry])
        let url = GroupScopedStorage.movieCloudDirtyJournalURL(root: directory.url, groupId: "group-a")
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url)

        #expect(throws: (any Error).self) { try journal.entriesStrict(groupId: "group-a") }
        #expect(throws: (any Error).self) { try journal.recordChanges(saves: [], deleteIDs: [first.id], groupId: "group-a") }
        #expect(try Data(contentsOf: url) == data)
    }

    @Test(arguments: [false, true])
    func legacySaveWithoutPayloadRequiresItsExactMovieInTheReadableCache(missingMovie: Bool) throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "group-a")
        defer { fixture.cleanup() }
        let entry = MovieCloudDirtyJournalEntry(
            movieId: missingMovie ? UUID() : fixture.movie.id,
            operation: .save, token: UUID(), updatedAt: Date(), isBacklog: true, movie: nil
        )
        let url = GroupScopedStorage.movieCloudDirtyJournalURL(root: fixture.rootURL, groupId: "group-a")
        let original = try JSONEncoder().encode([entry])
        try original.write(to: url)
        let store = fixture.makeStore(useCloud: false)

        #expect(try Data(contentsOf: url) == original)
        if missingMovie {
            #expect(store.cacheLoadErrors[store.groupKey("group-a")] != nil)
            #expect(try fixture.persistence.loadMoviesStrict(groupId: "group-a").map(\.id) == [fixture.movie.id])
        } else {
            #expect(store.movies.isEmpty)
            #expect(store.backlogMovies.map(\.id) == [fixture.movie.id])
            #expect(store.cacheLoadErrors[store.groupKey("group-a")] == nil)
        }
    }
}
