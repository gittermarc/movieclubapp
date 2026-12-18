import Foundation
import Testing
@testable import filmfreaks

/// Shared production stores, local transports and files for the cross-series journey.
/// Setup only writes the starting collection; every event and answer is a mutation.
@MainActor
final class AcceptanceJourneyFixture {
    let resources = DataSafetyResources(component: "acceptance-journey")
    let files = CompletionWorkflowFaultAccess()
    let control = CompletionWorkflowControl()
    let clock = AcceptanceJourneyClock()
    let handoffs = AppWindowRatingHandoffs()
    let movieTransport = CompletionWorkflowMovieTransport()
    let nightTransport = CompletionBatchTransport()
    let nightProbe = CompletionSyncProbe()
    let group = "acceptance-club"
    let member = User(id: UUID(uuidString: "00000000-0000-4000-8000-000000000091")!, name: "Gleicher Name")
    let namesake = User(id: UUID(uuidString: "00000000-0000-4000-8000-000000000092")!, name: "Gleicher Name")
    let backlog: Movie
    let alternative: Movie
    let watched: Movie
    let persistence: PersistenceManager
    var movies: MovieStore!
    var users: UserStore!
    var nights: MovieNightStore!
    var local: MovieNightLocalPersistence!
    var journal: MovieNightCompletionWorkflowJournal!
    var nightJournal: MovieNightCloudDirtyJournal!
    var coordinator: MovieNightCompletionCoordinator!
    let cloudQueues: Bool
    let discovery: AcceptanceJourneyDiscovery?
    var now: Date { get { clock.now } set { clock.now = newValue } }

    init(cloudQueues: Bool = false, includeAlternative: Bool = false,
         discovery: AcceptanceJourneyDiscovery? = nil) throws {
        self.cloudQueues = cloudQueues
        self.discovery = discovery
        persistence = PersistenceManager(baseDir: resources.rootURL, userDefaults: resources.defaults,
            debounceSeconds: 600, fileAccess: files)
        var backlog = Movie(id: UUID(uuidString: "00000000-0000-4000-8000-000000000093")!,
            title: "Gemeinsam gewählt", year: "2026")
        backlog.groupId = group
        backlog.addedById = namesake.id
        backlog.addedByName = namesake.name
        backlog.suggestedBy = namesake.name
        if discovery != nil {
            backlog.genreIds = [28]
            backlog.addedAt = clock.now
        }
        self.backlog = backlog
        var alternative = Movie(id: UUID(uuidString: "00000000-0000-4000-8000-000000000095")!,
            title: "Andere gemeinsame Auswahl", year: "2025")
        alternative.groupId = group
        self.alternative = alternative
        var watched = Movie(id: UUID(uuidString: "00000000-0000-4000-8000-000000000094")!,
            title: "Historisch ohne Sichtungsdatum", year: "2024")
        watched.groupId = group
        watched.watchedDate = nil
        watched.watchedLocation = "Historischer Ort"
        self.watched = watched
        resources.defaults.set(group, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        let history = discovery?.history(group: group, author: member) ?? []
        try persistence.saveMoviesImmediately([watched] + history, groupId: group)
        try persistence.saveBacklogMoviesImmediately(includeAlternative ? [backlog, alternative] : [backlog], groupId: group)
        persistence.saveUsers([member, namesake], groupId: group)
        persistence.flushPendingWritesForTesting()
        makeStores()
    }

    func ready() async { await nights.initialLoadTask?.value }

    func authority() -> MovieNightPlanningAuthority {
        MovieNightPlanningAuthority(movies: movies, users: users, nights: nights,
            authorization: { [control] _ in control.currentAuthorization() },
            verify: { [control] _ in try await control.verify() })
    }

    func makePlannedEvent() async throws -> MovieNightEvent {
        await ready()
        let event = nights.proposeEvent(groupId: group, proposedStart: now.addingTimeInterval(-300),
            suggestedMovie: MovieNightMovieRef(movie: backlog), proposerUserId: member.id, proposerName: member.name)
        await nights.flushPendingPersistence()
        #expect(nights.localPersistenceError == nil)
        return event
    }

    func request(event: MovieNightEvent, movieID: UUID? = nil,
                 withoutMovie: Bool = false) throws -> MovieNightCompletionWorkflowRequest {
        try coordinator.prepare(eventID: event.id, movieID: withoutMovie ? nil : movieID ?? backlog.id,
            watchedDate: event.proposedStart, location: "Heimkino")
    }

    func restart() async {
        await drain()
        persistence.cancelPendingWritesForTesting()
        makeStores()
        await ready()
    }

    func cleanup() async {
        discovery?.detailGate.release()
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
        movies.cloudSyncCoordinator = nil
        nights.cloudSyncCoordinator = nil
    }

    private func makeStores() {
        discovery?.ratingClock.now = clock.now
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: persistence, defaults: resources.defaults,
            movieJournal: MovieCloudDirtyJournal(rootURL: resources.rootURL, fileAccess: files),
            ratingTiming: discovery?.ratingClock,
            networkIsAvailable: { [movieTransport] in movieTransport.online },
            automaticallyStartCloudSync: false, automaticallyLoadInitialCloudData: false,
            quickAddEnrichmentQueue: discovery?.queue(now: clock.now),
            quickAddNow: { [clock] in clock.now }))
        self.movies = movies
        users = UserStore(useCloud: false, persistence: persistence, defaults: resources.defaults,
            automaticallyLoadInitialCloudData: false, contextProvider: { movies.ratingWriteContext })
        users.activate(context: movies.ratingWriteContext)
        users.selectedUser = member
        local = MovieNightLocalPersistence(baseDirectory: resources.rootURL.appendingPathComponent("nights"),
            fileAccess: files.nightAccess)
        nightJournal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL, fileAccess: files.nightAccess)
        nights = MovieNightStore(useCloud: false, persistence: local, defaults: resources.defaults,
            contextProvider: { movies.ratingWriteContext })
        nights.activate(context: movies.ratingWriteContext)
        journal = MovieNightCompletionWorkflowJournal(rootURL: resources.rootURL, fileAccess: files)
        coordinator = MovieNightCompletionCoordinator(movieStore: movies, userStore: users, movieNightStore: nights,
            journal: journal, handoffs: handoffs, authorization: { [control] _ in control.currentAuthorization() },
            verifyWriteAccess: { [control] _ in try await control.verify() }, now: { [clock] in clock.now },
            didReach: { [control] in try await control.step($0) })
        if cloudQueues { installQueues() }
    }
}

@MainActor
final class AcceptanceJourneyClock {
    var now = Date(timeIntervalSince1970: 1_800_000_000)
}
