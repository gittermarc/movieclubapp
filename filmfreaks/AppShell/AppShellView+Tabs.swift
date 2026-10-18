internal import SwiftUI

extension AppShellView {
    var tabSelection: Binding<AppTab> {
        Binding(get: { navigation.selectedTab }, set: { tab in
            let context = movieStore.ratingWriteContext
            ratingHandoff.request {
                guard movieStore.ratingWriteContext == context else { return }
                navigation.selectedTab = tab
            }
        })
    }

    var shellTabs: some View {
        TabView(selection: tabSelection) {
            Tab("Club", systemImage: "person.3.fill", value: AppTab.club) { clubStack }
            Tab("Filme", systemImage: "film", value: AppTab.movies) { moviesStack }
            Tab("Entdecken", systemImage: "sparkle.magnifyingglass", value: AppTab.discover) { discoverStack }
            Tab("Statistik", systemImage: "chart.bar.fill", value: AppTab.stats) { statsStack }
            Tab("Einstellungen", systemImage: "gearshape", value: AppTab.settings) { settingsStack }
        }
        .tabViewStyle(.sidebarAdaptable)
    }

    var clubStack: some View {
        let show = presentationAction
        return NavigationStack(path: $navigation.clubPath) {
            ClubHomeView(onboarding: onboarding,
                         onGroups: { show(.groups) }, onMembers: { show(.users) },
                         onRefresh: refreshCollection)
                .navigationDestination(for: AppClubDestination.self, destination: clubDestination)
                .toolbar { shellToolbar }
        }
    }

    var moviesStack: some View {
        AppMoviesSplitView(navigation: navigation, draftStore: draftStore,
                           onAction: handleLibraryAction, onRefresh: refreshCollection,
                           globalToolbar: shellToolbar)
    }

    var discoverStack: some View {
        NavigationStack {
            AppShellDiscoverView(viewModel: searchViewModel, movieStore: movieStore, userStore: userStore,
                                 focusRequestID: navigation.discoverFocusRequestID)
                .accessibilityIdentifier("shell.tab.discover")
                .toolbar { shellToolbar }
        }
    }

    var statsStack: some View {
        NavigationStack(path: $navigation.statsPath) {
            StatsView(scrollRequest: navigation.statsScrollRequest,
                      onNavigate: { navigation.request(.statistics($0)) })
                .accessibilityIdentifier("shell.tab.stats")
                .navigationDestination(for: AppStatisticsDestination.self, destination: statsDestination)
                .toolbar { shellToolbar }
        }
    }

    var settingsStack: some View {
        NavigationStack(path: $navigation.settingsPath) {
            SettingsView()
                .accessibilityIdentifier("shell.tab.settings")
                .navigationDestination(for: SettingsDestination.self) { destination in
                    SettingsDestinationView(destination: destination)
                        .toolbar { shellToolbar }
                }
                .toolbar { shellToolbar }
        }
    }

    @ToolbarContentBuilder
    var shellToolbar: some ToolbarContent {
        AppShellToolbar(onPresentation: presentationAction)
        if pushInbox.deliveryPaused, pushInbox.pendingCount > 0 {
            ToolbarItem(id: "shell.push.retry", placement: .topBarTrailing) {
                Button("Mitteilung öffnen", systemImage: "bell.badge") {
                    pushInbox.resumeDelivery()
                    drainPushInbox()
                }
                .accessibilityIdentifier("shell.push.retry")
            }
        }
    }

}
