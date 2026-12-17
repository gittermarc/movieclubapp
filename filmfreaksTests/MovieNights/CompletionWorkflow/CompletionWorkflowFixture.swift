import Foundation
import Testing
@testable import filmfreaks

/// Each workflow owns its notification mirror across store restarts.
/// The canonical per-group selection still uses the real isolated suite.
@MainActor
final class CompletionNotificationIdentity: UserStoreNotificationIdentity {
    private(set) var id: UUID?
    private(set) var name: String?

    func update(id: UUID?, name: String?) {
        self.id = id
        let trimmed = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        self.name = trimmed.isEmpty ? nil : trimmed
    }
}

@MainActor
final class CompletionWorkflowFixture {
    let resources = DataSafetyResources(component: "completion-workflow")
    let notificationIdentity = CompletionNotificationIdentity()
    let files = CompletionWorkflowFaultAccess()
    let control = CompletionWorkflowControl()
    let handoffs = AppWindowRatingHandoffs()
    let movieTransport = CompletionWorkflowMovieTransport()
    let nightTransport = CompletionBatchTransport()
    let nightProbe = CompletionSyncProbe()
    let member = User(id: CompletionTestData.actor, name: "Gleicher Name")
    let namesake = User(id: UUID(), name: "Gleicher Name")
    let group = CompletionTestData.group
    let backlog: Movie
    let watched: Movie
    let event: MovieNightEvent
    let persistence: PersistenceManager
    var movies: MovieStore!
    var users: UserStore!
    var nights: MovieNightStore!
    var local: MovieNightLocalPersistence!
    var journal: MovieNightCompletionWorkflowJournal!
    var nightJournal: MovieNightCloudDirtyJournal!
    var coordinator: MovieNightCompletionCoordinator!
    private let cloudQueues: Bool
    private let cloudLoader: (any MovieStoreCloudLoading)?

    init(cloudQueues: Bool = false, watchedDate: Date? = Date(timeIntervalSince1970: 1_789_000_000),
         cloudLoader: (any MovieStoreCloudLoading)? = nil) throws {
        self.cloudQueues = cloudQueues
        self.cloudLoader = cloudLoader
        persistence = PersistenceManager(baseDir: resources.rootURL, userDefaults: resources.defaults,
            debounceSeconds: 600, fileAccess: files)
        var backlog = Movie(title: "Der tatsächliche Film", year: "1995")
        backlog.groupId = group
        backlog.groupName = "Unser Club"
        backlog.tmdbId = 123
        backlog.suggestedBy = "Vorschlag bleibt"
        backlog.addedById = namesake.id
        backlog.addedByName = namesake.name
        backlog.addedAt = CompletionTestData.date.addingTimeInterval(-86_400)
        backlog.genres = ["Drama"]
        backlog.posterPath = "/local-reference.jpg"
        backlog.watchedLocation = "Bisheriger Ort"
        backlog.ratings = [Rating(reviewerId: member.id, reviewerName: member.name, scores: [:], comment: "Reiner Text")]
        self.backlog = backlog
        var watched = Movie(title: "Bereits gesehen", year: "2005")
        watched.groupId = group
        watched.watchedDate = watchedDate
        watched.watchedLocation = "Historischer Ort"
        watched.ratings = [Rating(reviewerId: member.id, reviewerName: member.name, scores: [.action: 2], comment: "Vorhanden")]
        self.watched = watched
        var event = CompletionTestData.event()
        event.suggestedMovie = MovieNightMovieRef(movie: backlog)
        self.event = event
        resources.defaults.set(group, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        try persistence.saveMoviesImmediately([watched], groupId: group)
        try persistence.saveBacklogMoviesImmediately([backlog], groupId: group)
        persistence.saveUsers([member, namesake], groupId: group)
        try persistence.saveMoviesImmediately([], groupId: "completion-other")
        try persistence.saveBacklogMoviesImmediately([], groupId: "completion-other")
        persistence.saveUsers([member, namesake], groupId: "completion-other")
        persistence.flushPendingWritesForTesting()
        makeStores()
    }

    func seed() async throws {
        await nights.initialLoadTask?.value
        nights.eventsByGroup[group] = [event]
        nights.persist()
        await nights.flushPendingPersistence()
        #expect(nights.localPersistenceError == nil)
    }

    func request(movieID: UUID? = nil, withoutMovie: Bool = false,
                 location: String? = "Bestätigter Ort") throws -> MovieNightCompletionWorkflowRequest {
        try coordinator.prepare(eventID: event.id, movieID: withoutMovie ? nil : movieID ?? backlog.id,
            watchedDate: control.instant.addingTimeInterval(-300), location: location)
    }

    func activate(_ id: String?) {
        movies.activateGroup(id: id, name: id, refresh: false)
        users.activate(context: movies.ratingWriteContext)
        nights.activate(context: movies.ratingWriteContext)
        users.selectedUser = member
    }

    func restart() async {
        await drain()
        persistence.cancelPendingWritesForTesting()
        makeStores()
        await nights.initialLoadTask?.value
    }

    func cleanup() async {
        files.reset()
        control.stepGate.release()
        control.accessGate?.release()
        movieTransport.gate?.release()
        await drain()
        persistence.cancelPendingWritesForTesting()
        try? resources.dispose()
    }

    private func drain() async {
        await nights.flushPendingPersistence()
        nights.cloudSyncCoordinator?.cancelScheduledFlush()
        movies.ratingSyncCoordinator?.cancelScheduledFlush()
        await movies.cloudSyncCoordinator?.pauseAndDrain()
    }

    private func makeStores() {
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: persistence, defaults: resources.defaults,
            movieJournal: MovieCloudDirtyJournal(rootURL: resources.rootURL, fileAccess: files),
            cloudLoader: cloudLoader,
            networkIsAvailable: { [movieTransport] in movieTransport.online },
            automaticallyStartCloudSync: false, automaticallyLoadInitialCloudData: false))
        self.movies = movies
        users = UserStore(useCloud: false, persistence: persistence, defaults: resources.defaults,
            automaticallyLoadInitialCloudData: false, notificationIdentity: notificationIdentity,
            contextProvider: { movies.ratingWriteContext })
        users.activate(context: movies.ratingWriteContext)
        users.selectedUser = member
        local = MovieNightLocalPersistence(baseDirectory: resources.rootURL.appendingPathComponent("nights"), fileAccess: files.nightAccess)
        nightJournal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL, fileAccess: files.nightAccess)
        nights = MovieNightStore(useCloud: false, persistence: local, defaults: resources.defaults,
            contextProvider: { movies.ratingWriteContext })
        nights.activate(context: movies.ratingWriteContext)
        journal = MovieNightCompletionWorkflowJournal(rootURL: resources.rootURL, fileAccess: files)
        coordinator = MovieNightCompletionCoordinator(movieStore: movies, userStore: users, movieNightStore: nights,
            journal: journal, handoffs: handoffs, authorization: { [control] _ in control.currentAuthorization() },
            verifyWriteAccess: { [control] _ in try await control.verify() }, now: { [control] in control.instant },
            didReach: { [control] in try await control.step($0) })
        if cloudQueues { installQueues() }
    }

    private func installQueues() {
        let movies = self.movies!
        movies.cloudSyncCoordinator = MovieCloudSyncCoordinator(cloudStore: movieTransport,
            contextProvider: { movies.ratingWriteContext }, beginSync: {}, endSync: {},
            networkIsAvailable: { [movieTransport] in movieTransport.online },
            pendingCountDidChange: { _, _ in }, batchDidSucceed: { _ in }, batchDidFail: { _, _ in },
            dirtyJournal: movies.movieDirtyJournal, waitForDebounce: { _ in throw CancellationError() })
        movies.restorePendingMovieCloudWritesForCurrentGroup()
        nightProbe.online = false
        let nights = self.nights!
        nights.cloudSyncCoordinator = nightProbe.coordinator(transport: nightTransport, journal: nightJournal,
            onACK: { [weak nights] in nights?.acknowledgeCompletion($0) })
        nights.cloudSyncCoordinator?.restorePendingChangesFromJournal()
    }
}
