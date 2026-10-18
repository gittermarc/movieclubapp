internal import SwiftUI

struct ContentView: View {
    let draftStore: RatingDraftStore?

    init(draftStore: RatingDraftStore? = nil) {
        self.draftStore = draftStore
    }

    @EnvironmentObject var movieStore: MovieStore
    @EnvironmentObject var movieNightStore: MovieNightStore
    @EnvironmentObject var userStore: UserStore
    @EnvironmentObject var groupStore: CloudKitGroupStore
    @EnvironmentObject var displaySettings: DisplaySettings

    @State var route: ContentRoute?
    @AppStorage("Onboarding_HasSeenQuickStart", store: DataSafetyRuntime.defaults) var hasSeenQuickStart = false
    @State private var onboardingChecklistExpanded = true
    @StateObject private var activityModel = ContentActivityPreviewModel()

    var onboarding: ContentOnboarding.State {
        ContentOnboarding.makeState(movieStore: movieStore, userStore: userStore)
    }

    var body: some View {
        applyingLifecycleObservers(
            to: NavigationStack {
                ZStack {
                    Color(.systemGroupedBackground).ignoresSafeArea()
                    VStack(spacing: 0) {
                        ClubContextHeaderView(onAction: handleContextAction)
                        onboardingChecklist
                        MovieLibraryView(
                            draftStore: draftStore,
                            onAction: handleLibraryAction,
                            onRefresh: performPullToRefresh
                        )
                    }
                }
                .navigationTitle("The Movie Club")
                .toolbar {
                    ContentToolbar(route: $route, trackSearchOpened: trackSearchOpened)
                }
                .contentRouting(
                    route: $route,
                    hasSeenQuickStart: $hasSeenQuickStart,
                    trackSearchOpened: trackSearchOpened,
                    draftStore: draftStore
                )
            }
        )
        .environment(\.clubActivityModel, activityModel)
        .onAppear {
            activityModel.bind(movieStore: movieStore, movieNightStore: movieNightStore,
                               userStore: userStore, displaySettings: displaySettings)
        }
    }

    @ViewBuilder
    private var onboardingChecklist: some View {
        if onboarding.shouldShowChecklist {
            ContentOnboardingChecklistView(
                isExpanded: $onboardingChecklistExpanded,
                stepsCompletedCount: onboarding.stepsCompletedCount,
                isGroupStepComplete: onboarding.isGroupStepComplete,
                isMembersStepComplete: onboarding.isMembersStepComplete,
                isFirstMovieStepComplete: onboarding.isFirstMovieStepComplete,
                isFirstRatingStepComplete: onboarding.isFirstRatingStepComplete,
                hasAnyMoviesInCurrentGroup: onboarding.hasAnyMoviesInCurrentGroup,
                onTapGroups: { route = .groupSettings },
                onTapMembers: { route = .users },
                onTapSearch: { handleLibraryAction(.search) }
            )
            .padding(.horizontal)
            .padding(.top, 8)
        }
    }
}
