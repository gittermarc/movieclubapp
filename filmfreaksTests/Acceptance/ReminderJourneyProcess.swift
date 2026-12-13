import Combine
import Foundation
@testable import filmfreaks

/// One app lifetime. Discovery, domain reads and OS calls terminate at the
/// existing local adapters. The stores alone publish the read evidence.
@MainActor
final class ReminderJourneyProcess {
    let persistence: PersistenceManager
    let movies: MovieStore
    let users: UserStore
    let nights: MovieNightStore
    let groups: CloudKitGroupStore
    let members = MemberReadGate()
    let nightReader = MovieNightReadGate()
    let permissions = NotificationsPermissionManager(settings: { .authorized },
        requestAuthorization: { true })
    let owner: MovieNightReminderProcessOwner
    let refresh = AppRefreshCoordinator(maxAutomaticRetries: 0)
    let inbox = AppPushInbox()
    let navigation = AppShellState()
    let windowID = UUID()
    private var pathObservation: AnyCancellable?
    private(set) var opened: [UUID] = []

    init(resources: DataSafetyResources, group: GroupContext, clock: AcceptanceJourneyClock,
         client: MovieNightReminderSystemFake) throws {
        let defaults = resources.defaults, root = resources.rootURL
        let persistence = PersistenceManager(baseDir: root, userDefaults: defaults, debounceSeconds: 600)
        self.persistence = persistence
        let selection = AppLaunchSelection(persistence: persistence, defaults: defaults)
        let loader = MovieRatingIntegrationCloudLoader()
        let watched = try persistence.loadMoviesStrict(groupId: group.id)
        loader.movieSnapshot = MovieStoreCloudMovieSnapshot(
            entries: watched.map { CloudMovieEntry(movie: $0, isBacklog: false) },
            deletedMovieIDs: [], isFullSnapshot: true)
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: persistence, defaults: defaults, cloudLoader: loader,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            automaticallyLoadInitialCloudData: false, automaticallyEnrichMovieMetadata: false),
            launchSelection: selection)
        self.movies = movies
        members.immediateMembers = persistence.loadUsers(groupId: group.id).map {
            .init(id: $0.id, name: $0.name, avatarVersion: $0.avatarVersion)
        }
        let users = UserStore(useCloud: false, persistence: persistence, defaults: defaults,
            automaticallyLoadInitialCloudData: false, memberReader: members,
            launchSelection: selection, contextProvider: { movies.ratingWriteContext })
        self.users = users
        // A verified zone uses fetchMovieNightChanges. The unchanged delta
        // confirms the durable baseline written by proposeEvent and establish.
        nightReader.immediateSnapshot = .init(events: [], responses: [], activity: [], presets: [])
        let nights = MovieNightStore(useCloud: false,
            persistence: MovieNightLocalPersistence(baseDirectory: root.appendingPathComponent("nights")),
            defaults: defaults, cloudReader: nightReader, contextProvider: { movies.ratingWriteContext })
        self.nights = nights
        let reader = GroupDiscoveryTestReader()
        reader.add(group)
        let groups = CloudKitGroupStore(reader: reader, defaults: defaults, notificationCenter: NotificationCenter())
        self.groups = groups
        let goals = GoalsStore(userDefaults: defaults, cloudStore: GoalsContextCloud(),
            contextProvider: { movies.ratingWriteContext })
        refresh.configure(services: AppRefreshServices(
            currentContext: { movies.ratingWriteContext },
            discover: { await groups.refresh() },
            isDiscoveryCurrent: { groups.isCurrent($0) },
            alignContext: { users.activate(context: $0); nights.activate(context: $0); goals.activate(context: $0) },
            flushPending: { _, _ in },
            refreshMovies: { await movies.refreshFromCloudResult(context: $0, force: $1) },
            refreshMembers: { await users.refreshFromCloudResult(context: $0, force: $1) },
            refreshMovieNights: { await nights.refreshFromCloudResult(context: $0, force: $1) },
            refreshGoals: { await goals.syncFromCloudResult(context: $0) },
            invalidateReads: {
                movies.invalidateCloudRefreshRuntime()
                users.invalidateRefreshSession()
                nights.invalidateRefreshSession()
                goals.invalidateRefreshSession()
            }, networkIsAvailable: { true }))
        navigation.activate(context: movies.ratingWriteContext)
        let owner = MovieNightReminderProcessOwner(movies: movies, users: users, nights: nights, groups: groups,
            preferences: MovieNightReminderPreferenceStore(persistence: MovieNightReminderFilePersistence(rootURL: root)),
            ledger: MovieNightReminderSourceLedger(persistence: MovieNightReminderFilePersistence(
                rootURL: root, fileName: "journey-sources.json")),
            client: client, permissions: permissions,
            openingReceipts: MovieNightReminderReceiptStore(persistence: MovieNightReminderFilePersistence(
                rootURL: root, fileName: "journey-receipts.json")),
            now: { clock.now }, allowsRuntime: { true }, observesSystem: false)
        self.owner = owner
        pathObservation = navigation.$clubPath.dropFirst().sink { [weak self] path in
            if case .movieNight(let selection) = path.last {
                self?.opened.append(selection.eventID)
            }
        }
        movies.contextDidActivate = { [weak refresh] in refresh?.contextDidChange($0) }
        refresh.didComplete = { [weak inbox, weak owner] result in
            guard result.isSuccessful else { return }
            inbox?.resumeDeliveryAfterRefresh()
            owner?.requestReconcile()
        }
    }

    func drain() async {
        members.releaseAll()
        nightReader.releaseAll()
        await nights.flushPendingPersistence()
        await owner.reconciler.waitUntilIdle()
        persistence.flushPendingWritesForTesting()
        persistence.cancelPendingWritesForTesting()
    }
}
