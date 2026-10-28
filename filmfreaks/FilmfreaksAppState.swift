import Foundation
import Combine

/// Process-wide ownership remains at App level, including when more than one window
/// is created. Test and preview processes construct no live environment at all.
@MainActor
final class FilmfreaksAppState: ObservableObject {
    let live: FilmfreaksLiveAppEnvironment?

    init() {
        let runtime = DataSafetyRuntime.prepareForAppBootstrap()
        if !runtime.allowsLiveServices {
            live = nil
            return
        }
        live = FilmfreaksLiveAppEnvironment()
    }
}

@MainActor
final class FilmfreaksLiveAppEnvironment: ObservableObject {
    let movieStore: MovieStore
    let goalsStore: GoalsStore
    let movieNightStore: MovieNightStore
    let userStore: UserStore
    let groupStore: CloudKitGroupStore
    let networkMonitor: NetworkMonitor
    let displaySettings: DisplaySettings
    let appRefresh: AppRefreshCoordinator
    let movieNightCompletion: MovieNightCompletionCoordinator
    let movieNightReminders: MovieNightReminderProcessOwner
    let planningMetadata: MoviePlanningEnrichmentService
    let startupPresentation = AppStartupPresentation.live()

    var refreshObservers: [NSObjectProtocol] = []
    var networkObservation: AnyCancellable?

    init?() {
        // Keep direct construction safe as well as the normal AppState path.
        // No domain dependency or productive persistence is touched first.
        guard DataSafetyRuntime.prepareForAppBootstrap().allowsLiveServices else { return nil }
        let movies = MovieStore(useCloud: true, dependencies: MovieStoreDependencies(
            automaticallyLoadInitialCloudData: false
        ))
        movieStore = movies
        userStore = UserStore(automaticallyLoadInitialCloudData: false,
                              contextProvider: { movies.ratingWriteContext })
        movieNightStore = MovieNightStore(contextProvider: { movies.ratingWriteContext })
        goalsStore = GoalsStore(contextProvider: { movies.ratingWriteContext })
        let groups = CloudKitGroupStore()
        groupStore = groups
        networkMonitor = NetworkMonitor.shared
        displaySettings = DisplaySettings()
        appRefresh = AppRefreshCoordinator()
        planningMetadata = .processShared
        movieNightCompletion = MovieNightCompletionCoordinator(movieStore: movies, userStore: userStore,
            movieNightStore: movieNightStore,
            journal: MovieNightCompletionWorkflowJournal(rootURL: movies.persistence.rootURL),
            handoffs: AppPushInbox.shared.handoffs,
            authorization: { MovieNightCompletionLiveAccess.ticket(context: $0, groups: groups) },
            verifyWriteAccess: { try await MovieNightCompletionLiveAccess.verify(context: $0, groups: groups) })
        movieNightReminders = MovieNightReminderProcessOwner(movies: movies, users: userStore,
            nights: movieNightStore, groups: groups, preferences: .shared,
            ledger: MovieNightReminderSourceLedger(persistence: MovieNightReminderFilePersistence(
                rootURL: movies.persistence.rootURL, fileName: "reminderSources-v1.json",
                allowsAccess: { DataSafetyRuntime.allowsLiveServices })),
            client: MovieNightUNNotificationClient(), permissions: .shared,
            openingReceipts: MovieNightReminderReceiptStore(persistence: MovieNightReminderFilePersistence(
                rootURL: movies.persistence.rootURL, fileName: "reminderDeliveryReceipts-v1.json",
                allowsAccess: { DataSafetyRuntime.allowsLiveServices })))
        installReminderOpeningAdmission()
        installPlanningDeliveryAdmission()
        installRefreshOwnership()
    }
}
