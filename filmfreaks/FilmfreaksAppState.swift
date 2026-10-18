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
    @Published var showSplash = true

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
        groupStore = CloudKitGroupStore()
        networkMonitor = NetworkMonitor.shared
        displaySettings = DisplaySettings()
        appRefresh = AppRefreshCoordinator()
        installRefreshOwnership()
    }
}
