//
//  ContentRouting.swift
//  filmfreaks
//
//  Created by Marc Fechner on 05.02.26.
//

internal import SwiftUI

/// Central routing enum for sheets opened from `ContentView`.
internal enum ContentRoute: Identifiable, Equatable {
    case settings
    case quickStart
    case movieSearch
    case users
    case stats
    case timeline
    case calendar
    case activity
    case goals
    case groupSettings
    case movieRating(MovieRatingFlowRequest)

    internal var id: String {
        switch self {
        case .settings: return "settings"
        case .quickStart: return "quickStart"
        case .movieSearch: return "movieSearch"
        case .users: return "users"
        case .stats: return "stats"
        case .timeline: return "timeline"
        case .calendar: return "calendar"
        case .activity: return "activity"
        case .goals: return "goals"
        case .groupSettings: return "groupSettings"
        case .movieRating(let request): return "movieRating.\(request.id)"
        }
    }
}

internal extension View {

    /// Attaches all sheet routing used by `ContentView`.
    func contentRouting(
        route: Binding<ContentRoute?>,
        hasSeenQuickStart: Binding<Bool>,
        trackSearchOpened: @escaping () -> Void,
        draftStore: RatingDraftStore? = nil
    ) -> some View {
        modifier(
            ContentRoutingModifier(
                route: route,
                hasSeenQuickStart: hasSeenQuickStart,
                trackSearchOpened: trackSearchOpened,
                draftStore: draftStore
            )
        )
    }
}

private struct ContentRoutingModifier: ViewModifier {
    @Environment(\.appRatingHandoff) private var ratingHandoff

    @Binding var route: ContentRoute?
    @Binding var hasSeenQuickStart: Bool

    let trackSearchOpened: () -> Void
    let draftStore: RatingDraftStore?

    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var displaySettings: DisplaySettings

    @StateObject private var searchViewModel = MovieSearchViewModel(existingWatched: [])

    @State private var lastPresentedRoute: ContentRoute? = nil

    func body(content: Content) -> some View {
        content
            .sheet(item: $route, onDismiss: handleDismiss) { presented in
                routedSheet(for: presented)
                    .onAppear {
                        lastPresentedRoute = presented
                    }
            }
    }

    private func handleDismiss() {
        let dismissedRoute = lastPresentedRoute
        if lastPresentedRoute == .quickStart {
            // Matches the previous behavior: once the quick start is dismissed,
            // it should not be shown again on next launch.
            hasSeenQuickStart = true
        }
        lastPresentedRoute = nil
        if case .movieRating(let request)? = dismissedRoute {
            ratingHandoff?.didDismiss(id: request.id)
        }
    }

    @ViewBuilder
    private func routedSheet(for route: ContentRoute) -> some View {
        switch route {
        case .settings:
            themed(SettingsSheetView())

        case .quickStart:
            themed(
                QuickStartView(
                    onOpenGroups: { switchRoute(to: .groupSettings) },
                    onOpenUsers: { switchRoute(to: .users) },
                    onOpenSearch: {
                        trackSearchOpened()
                        switchRoute(to: .movieSearch)
                    },
                    onDone: {
                        hasSeenQuickStart = true
                        self.route = nil
                    }
                )
            )

        case .movieSearch:
            themed(
                MovieSearchSheetView(
                    viewModel: searchViewModel,
                    store: movieStore,
                    userStore: userStore
                )
            )

        case .users:
            themed(UsersView())

        case .stats:
            themed(StatsSheetView())

        case .timeline:
            themed(
                TimelineSheetView()
                    .environmentObject(movieStore)
                    .environmentObject(userStore)
            )

        case .calendar:
            themed(MovieNightPlanningSheetView(initialSection: .calendar))

        case .activity:
            themed(
                GroupActivitySheetView()
                    .environmentObject(movieStore)
                    .environmentObject(displaySettings)
            )

        case .goals:
            themed(
                GoalsSheetView()
                    .environmentObject(movieStore)
                    .environmentObject(userStore)
            )

        case .groupSettings:
            themed(
                NavigationStack {
                    GroupSettingsView()
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Fertig") {
                                    self.route = nil
                                }
                            }
                        }
                }
            )

        case .movieRating(let request):
            themed(
                MovieRatingFlowHost(request: request, draftStore: draftStore)
                    .environmentObject(movieStore)
                    .environmentObject(userStore)
                    .environmentObject(displaySettings)
            )
        }
    }

    private func themed<V: View>(_ view: V) -> some View {
        view
            .preferredColorScheme(displaySettings.preferredColorScheme)
            .tint(displaySettings.tintColor)
    }

    private func switchRoute(to newRoute: ContentRoute) {
        // Close current sheet first, then open the target sheet.
        route = nil
        DispatchQueue.main.async {
            route = newRoute
        }
    }

}
