import Combine

/// Process-wide ownership remains at App level, including when more than one window
/// is created. The explicit Debug test mode constructs no live environment at all.
@MainActor
final class FilmfreaksAppState: ObservableObject {
    let live: FilmfreaksLiveAppEnvironment?

    init() {
        #if DEBUG
        if RatingDraftUITestConfiguration.isEnabled {
            live = nil
            return
        }
        #endif
        live = FilmfreaksLiveAppEnvironment()
    }
}

@MainActor
final class FilmfreaksLiveAppEnvironment: ObservableObject {
    let movieStore = MovieStore(useCloud: true)
    lazy var goalsStore = GoalsStore(contextProvider: { [movieStore] in movieStore.ratingWriteContext })
    let movieNightStore = MovieNightStore()
    let userStore = UserStore()
    let groupStore = CloudKitGroupStore()
    let networkMonitor = NetworkMonitor.shared
    let displaySettings = DisplaySettings()
    let appRefresh = AppRefreshCoordinator()
    @Published var showSplash = true
}
