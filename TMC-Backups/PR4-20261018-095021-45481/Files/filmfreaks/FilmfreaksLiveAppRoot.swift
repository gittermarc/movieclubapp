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
            AppShellView(isReady: !state.showSplash)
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
        }
        .preferredColorScheme(displaySettings.preferredColorScheme)
        .tint(displaySettings.tintColor)
        .fontDesign(displaySettings.preferredFontDesign)
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }

            // Wenn die App wieder aktiv wird: Cloud-Daten nachziehen.
            // (Ohne Subscriptions ist das der einfachste Weg, damit Bewertungen/Filme anderer Geräte sichtbar werden.)
            state.appRefresh.triggerRefresh {
                await groupStore.refresh()

                // Sobald GroupContexts geladen sind, können ausstehende Filmabend-Änderungen
                // sicher in die richtige DB/Zone geflusht werden (ohne Public-Fallback).
                movieNightStore.flushPendingCloudChanges()

                await movieStore.refreshFromCloud(force: false)
                await userStore.refreshFromCloud(force: false)
                await movieNightStore.refreshFromCloud(groupId: movieStore.currentGroupId, force: false)
            }
        }
    }
}
