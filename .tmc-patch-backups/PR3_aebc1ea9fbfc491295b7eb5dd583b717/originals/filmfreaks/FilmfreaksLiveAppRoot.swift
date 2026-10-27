internal import SwiftUI

/// Displays the single app-owned environment. Windows never construct their own sync stores.
@MainActor
struct FilmfreaksLiveAppRoot: View {
    @ObservedObject var state: FilmfreaksLiveAppEnvironment
    @ObservedObject private var movieStore: MovieStore
    @ObservedObject private var displaySettings: DisplaySettings
    let scenePhase: ScenePhase

    init(state: FilmfreaksLiveAppEnvironment, scenePhase: ScenePhase) {
        self.state = state
        self.movieStore = state.movieStore
        self.displaySettings = state.displaySettings
        self.scenePhase = scenePhase
    }

    private var movieNightStore: MovieNightStore { state.movieNightStore }
    private var userStore: UserStore { state.userStore }
    private var groupStore: CloudKitGroupStore { state.groupStore }
    private var networkMonitor: NetworkMonitor { state.networkMonitor }

    var body: some View {
        ZStack {
            AppShellView(isReady: !state.showSplash, onRefresh: refreshFromUser)
                .environmentObject(movieStore)
                .environmentObject(state.goalsStore)
                .environmentObject(movieNightStore)
                .environmentObject(userStore)
                .environmentObject(groupStore)
                .environmentObject(networkMonitor)

            // Non-blocking banner/toast for things like CloudKit share acceptance.
            ToastHost()
                .zIndex(4)

            if state.showSplash {
                SplashView {
                    withAnimation {
                        state.showSplash = false
                    }
                }
                .transition(.opacity)
                .zIndex(3)
            }
        }
        .environmentObject(displaySettings)
        .environment(\.movieNightCompletion, state.movieNightCompletion)
        .environment(\.movieSelectionMetadata, .init(service: state.planningMetadata, groups: groupStore))
        .environment(\.appRefreshAction, { reason, context in
            await state.appRefresh.request(reason: reason, context: context)
        })
        .onChange(of: scenePhase, initial: true) { _, newPhase in
            guard newPhase == .active else { return }
            state.requestRefresh(.appActivation)
        }
        .preferredColorScheme(displaySettings.preferredColorScheme)
        .tint(displaySettings.tintColor)
        .fontDesign(displaySettings.preferredFontDesign)
    }

    private func refreshFromUser() async {
        let context = movieStore.ratingWriteContext
        _ = await state.appRefresh.request(reason: .pullToRefresh, context: context)
    }
}
