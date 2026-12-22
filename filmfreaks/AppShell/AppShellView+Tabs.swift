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
            Tab("Club", systemImage: "person.3.fill", value: AppTab.club) { clubStack.appShellTabBackground() }
            Tab("Filme", systemImage: "film", value: AppTab.movies) { moviesStack.appShellTabBackground() }
            Tab("Entdecken", systemImage: "sparkle.magnifyingglass", value: AppTab.discover) {
                discoverStack.appShellTabBackground()
            }
            Tab("Statistik", systemImage: "chart.bar.fill", value: AppTab.stats) { statsStack.appShellTabBackground() }
            Tab("Einstellungen", systemImage: "gearshape", value: AppTab.settings) {
                settingsStack.appShellTabBackground()
            }
        }
        .tabViewStyle(.sidebarAdaptable)
    }

    var clubStack: some View {
        let show = presentationAction
        return NavigationStack(path: $navigation.clubPath) {
            ClubHomeView(onboarding: onboarding,
                         onGroups: { show(.groups) }, onMembers: { show(.users) },
                         onRefresh: refreshCollection)
                .appShellContextInset()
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
                // Accept the proposed height even when the pinned search row
                // has a larger ideal height. Any overflow stays below the inset.
                .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .top)
                // MovieSearchView already owns the always-visible native bar.
                .appShellContextInset(stylesNavigationBar: false)
                .toolbar { shellToolbar }
        }
        // The results reserve keyboard space internally. The navigation host
        // and the context inset must receive the same stable top edge.
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    var statsStack: some View {
        NavigationStack(path: $navigation.statsPath) {
            StatsView(scrollRequest: navigation.statsScrollRequest,
                      onNavigate: { navigation.request(.statistics($0)) },
                      viewModel: statsViewModel, personDetails: statsPersonDetailsModel)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("shell.tab.stats")
                .appShellContextInset()
                .navigationDestination(for: AppStatisticsDestination.self, destination: statsDestination)
                .toolbar { shellToolbar }
        }
    }

    private var settingsHost: SettingsHost {
        if let exportDependencies { return .window(navigation, exportDependencies) }
        guard DataSafetyRuntime.allowsLiveServices else { return .compatibility }
        return .window(navigation, .device)
    }

    var settingsStack: some View {
        let host = settingsHost
        return NavigationStack(path: $navigation.settingsPath) {
            SettingsView(host: host)
                .appShellContextInset()
                .navigationDestination(for: SettingsDestination.self) { destination in
                    SettingsDestinationView(destination: destination, host: host)
                        // The export owns its sanitized group label. The general
                        // header also renders activity, profile and library totals.
                        .appShellContextInset(isEnabled: destination != .collectionExport)
                        .toolbar { shellToolbar }
                }
                .toolbar { shellToolbar }
        }
    }

    @ToolbarContentBuilder
    var shellToolbar: some ToolbarContent {
        AppShellToolbar(onPresentation: presentationAction, showsSearchButton: offersSearchShortcut)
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

    private var offersSearchShortcut: Bool {
        guard !pushInbox.deliveryPaused || pushInbox.pendingCount == 0 else { return false }
        switch navigation.selectedTab {
        case .club: return navigation.clubPath.isEmpty
        case .movies: return navigation.isMovieCollectionPresented
        case .discover, .settings: return false
        case .stats: return navigation.statsPath.isEmpty
        }
    }

}
