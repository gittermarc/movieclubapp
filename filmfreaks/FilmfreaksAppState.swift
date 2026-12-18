import Foundation
import Combine
internal import UIKit

/// Process-wide ownership remains at App level, including when more than one window
/// is created. Test and preview processes construct no live environment at all.
@MainActor
final class FilmfreaksAppState: ObservableObject {
    @Published private(set) var live: FilmfreaksLiveAppEnvironment?

    init() {
        startWhenAvailable()
    }

    func startWhenAvailable() {
        guard live == nil, DataSafetyRuntime.prepareForAppBootstrap().allowsLiveServices,
              UIApplication.shared.isProtectedDataAvailable else { return }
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
    let movieFeedback: MovieFeedbackLifecycle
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
        guard DataSafetyRuntime.prepareForAppBootstrap().allowsLiveServices,
              UIApplication.shared.isProtectedDataAvailable else { return nil }
        #if DEBUG
        let probe = DefaultsLaunchProbe.check(
            root: GroupScopedStorage.applicationSupportRootURL(),
            defaults: DataSafetyRuntime.defaults, domain: Bundle.main.bundleIdentifier ?? "",
            processID: DataSafetyRuntime.processID
        )
        #else
        let probe: DefaultsLaunchProbe.Status? = nil
        #endif
        GroupActivitySessionStateStore.registerAppLaunch()
        let dependencies = MovieStoreDependencies(automaticallyLoadInitialCloudData: false)
        let selection = AppLaunchSelection(persistence: dependencies.persistence,
            defaults: dependencies.defaults, reportFailure: {
                ToastCenter.shared.show(.error(title: "Startauswahl nicht verfügbar",
                    message: "Bitte prüfe Gruppe und Profil. Die Auswahl konnte nicht sicher gelesen oder gespeichert werden."),
                    autoHideAfter: 8)
            })
        let movies = MovieStore(useCloud: true, dependencies: dependencies, launchSelection: selection)
        movieStore = movies
        userStore = UserStore(persistence: dependencies.persistence, defaults: dependencies.defaults,
            automaticallyLoadInitialCloudData: false, launchSelection: selection,
            contextProvider: { movies.ratingWriteContext })
        movieNightStore = MovieNightStore(contextProvider: { movies.ratingWriteContext })
        goalsStore = GoalsStore(contextProvider: { movies.ratingWriteContext })
        let groups = CloudKitGroupStore()
        groups.launchSelectionAccessDidEnd = { [weak selection] id in
            selection?.endAccess(groupID: id)
        }
        groupStore = groups
        let protection = MovieFeedbackProtection(initiallyAvailable: UIApplication.shared.isProtectedDataAvailable)
        movieFeedback = MovieFeedbackLifecycle(movies: movies, users: userStore, groups: groups,
            disk: MovieFeedbackDisk(root: dependencies.persistence.rootURL, allowsAccess: {
                DataSafetyRuntime.allowsLiveServices && protection.isAvailable
            }))
        networkMonitor = NetworkMonitor.shared
        let displayArchive = DisplaySettingsArchive(root: dependencies.persistence.rootURL, allowsAccess: {
            DataSafetyRuntime.allowsLiveServices && UIApplication.shared.isProtectedDataAvailable
        })
        displaySettings = DisplaySettings(defaults: dependencies.defaults, archive: displayArchive, launchProbe: probe)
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
