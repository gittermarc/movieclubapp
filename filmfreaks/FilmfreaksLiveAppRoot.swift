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
        .onChange(of: movieStore.ratingWriteContext, initial: true) { _, context in
            state.goalsStore.activate(context: context)
            if scenePhase == .active { requestSharedRefresh() }
        }
        .preferredColorScheme(displaySettings.preferredColorScheme)
        .tint(displaySettings.tintColor)
        .fontDesign(displaySettings.preferredFontDesign)
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            requestSharedRefresh()
        }
    }

    /// Group activation and app resume share the existing refresh coordinator.
    /// Reading Home or switching tabs never starts a separate fetch cascade.
    private func requestSharedRefresh() {
        let context = movieStore.ratingWriteContext
        state.appRefresh.triggerRefresh {
            await performSharedRefresh(context: context, force: false)
        }
    }

    private func refreshFromUser() async {
        let context = movieStore.ratingWriteContext
        await state.appRefresh.refreshNow {
            await performSharedRefresh(context: context, force: true)
        }
    }

    private func performSharedRefresh(context: MovieRatingWriteContext, force: Bool) async {
        guard movieStore.ratingWriteContext == context else { return }
        await groupStore.refresh()
        guard movieStore.ratingWriteContext == context else { return }
        movieNightStore.flushPendingCloudChanges()
        await movieStore.refreshFromCloud(force: force)
        guard movieStore.ratingWriteContext == context else { return }
        await userStore.refreshFromCloud(force: force)
        guard movieStore.ratingWriteContext == context else { return }
        await movieNightStore.refreshFromCloud(groupId: context.groupId, force: force)
        guard movieStore.ratingWriteContext == context else { return }
        await state.goalsStore.syncFromCloud(context: context)
    }
}
