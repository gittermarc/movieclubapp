import Foundation
import Testing
@testable import filmfreaks

extension ContentMovieItemsModelTests {
    @Test func rankingARealCollectionLeavesBothStoresFilesAndTransportsUntouched() async throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let resources = DataSafetyResources(component: "backlog-order")
        let access = BacklogCountingFiles()
        let persistence = PersistenceManager(baseDir: resources.rootURL, userDefaults: resources.defaults,
                                             fileAccess: access)
        defer {
            persistence.flushPendingWritesForTesting()
            persistence.cancelPendingWritesForTesting()
            do { try resources.dispose() }
            catch { Issue.record("Backlog fixture cleanup failed: \(error)") }
        }
        resources.defaults.set(Club.group, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        try persistence.saveMoviesImmediately(watchedExamples, groupId: Club.group)
        try persistence.saveBacklogMoviesImmediately(backlogExamples, groupId: Club.group)
        let metadataRequests = TestEventCounter()
        let metadata = OptionalMovieMetadataService(transport: .init(
            credits: { _ in
                metadataRequests.increment()
                throw CancellationError()
            },
            details: { _ in
                metadataRequests.increment()
                throw CancellationError()
            }
        ), now: { Club.date })
        let movieJournal = MovieCloudDirtyJournal(rootURL: resources.rootURL, fileAccess: access)
        let ratingJournal = RatingCoordinatorTestJournal(rootURL: resources.rootURL)
        let loader = OptionalTailCloudLoader(movie: watchedExamples[0])
        let transport = RatingCoordinatorTestTransport()
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: persistence, defaults: resources.defaults,
            ratingJournal: ratingJournal, movieJournal: movieJournal,
            ratingTiming: RatingCoordinatorTestClock(), cloudLoader: loader,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            automaticallyLoadInitialCloudData: false, quickAddNow: { Club.date },
            optionalMetadataService: metadata, automaticallyEnrichMovieMetadata: false
        ))
        movies.configureRatingSync(transport: transport)
        let users = UserStore(
            useCloud: false, persistence: persistence, defaults: resources.defaults,
            automaticallyLoadInitialCloudData: false, notificationIdentity: CompletionNotificationIdentity(),
            contextProvider: { movies.ratingWriteContext }
        )
        users.activate(context: movies.ratingWriteContext)
        users.users = [Club.strict, Club.generous]
        users.selectedUser = Club.generous
        persistence.flushPendingWritesForTesting()
        let originalWrites = access.writes.value
        try #require(originalWrites >= 2)
        let watched = movies.movies
        let backlog = movies.backlogMovies
        let members = users.users
        try #require(backlog.map(\.id) == [Club.id(21), Club.id(22)])
        let model = ContentMovieItemsModel(searchIndex: backlogIndex())
        for enabled in [false, true, false] {
            let input = capturedInputs(movies, users, enabled: enabled)
            model.update(input)
            try await waitForUpdate(model)
            let rows = model.backlogItems(for: input)
            let expected = enabled ? [Club.id(22), Club.id(21)] : [Club.id(21), Club.id(22)]
            #expect(rows.map(\.id) == expected)
            #expect(model.backlogHasEvidence == enabled)
            #expect(movies.movies == watched)
            #expect(movies.backlogMovies == backlog)
            #expect(users.users == members)
            #expect(users.selectedUser == Club.generous)
            persistence.flushPendingWritesForTesting()
            #expect(access.writes.value == originalWrites)
            #expect(ratingJournal.writes.isEmpty)
            #expect(metadataRequests.value == 0)
            #expect(transport.sent.isEmpty)
            #expect(loader.movieReads == 0 && loader.ratingReads == 0 && loader.commits == 0)
        }
    }
}

private nonisolated struct BacklogCountingFiles: PersistenceFileAccess {
    let writes = TestEventCounter()
    private let files = AtomicPersistenceFileAccess()

    func readDataIfPresent(at url: URL) throws -> Data? {
        try files.readDataIfPresent(at: url)
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        writes.increment()
        try files.writeDataAtomically(data, to: url)
    }

    func removeDirectoryIfPresent(at url: URL) throws {
        writes.increment()
        try files.removeDirectoryIfPresent(at: url)
    }
}
