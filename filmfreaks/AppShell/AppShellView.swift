internal import SwiftUI
internal import UIKit

/// Window-owned navigation over the single app-owned set of domain stores.
@MainActor
struct AppShellView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.appRefreshAction) var appRefresh
    @Environment(\.collectionExportDependencies) var exportDependencies
    @Environment(\.movieNightReminderOpening) var reminderOpeningOwner
    @EnvironmentObject var movieStore: MovieStore
    @EnvironmentObject var movieNightStore: MovieNightStore
    @EnvironmentObject var userStore: UserStore
    @EnvironmentObject var groupStore: CloudKitGroupStore
    @EnvironmentObject var displaySettings: DisplaySettings
    @EnvironmentObject var goalsStore: GoalsStore
    @StateObject var clubHomeModel: ClubHomeModel
    @StateObject var ratingDraftCatalog: RatingDraftCatalogModel
    @StateObject var activityModel = ContentActivityPreviewModel()
    @StateObject var navigation: AppShellState
    @StateObject var ratingHandoff = AppRatingHandoffCoordinator()
    @StateObject var ratingContinuation = MovieRatingContinuationModel()
    @StateObject var pushNavigation = AppPushNavigationCoordinator()
    @StateObject var searchViewModel: MovieSearchViewModel
    @ObservedObject var pushInbox: AppPushInbox
    @ObservedObject var quickStartCoordinator = AppQuickStartCoordinator.shared
    @AppStorage("Onboarding_HasSeenQuickStart", store: DataSafetyRuntime.defaults) var hasSeenQuickStart = false
    @State var windowID = UUID()
    @State var hasAppeared = false
    @State var lastPresentation: AppShellPresentation?
    @State var afterSheetDismissal: (() -> Void)?
    @State var afterSheetCancellation: (() -> Void)?
    @State var activePush: AppPushInbox.Request?
    @State var reminderOpeningSession: MovieNightReminderOpeningSession?
    @State var reminderRecovery: MovieNightReminderOpeningContext?
    let draftStore: RatingDraftStore
    let isReady: Bool
    let onLocalSetup: AppStartupPresentation.Completion
    let onRefresh: @MainActor () async -> Void
    let pushServices: AppPushNavigationServices?
    let statsViewModel: StatsViewModel?
    let statsPersonDetailsModel: StatsPersonDetailsModel?
    let yearInReviewClock: YearInReviewClock

    init(shellState: AppShellState? = nil, draftStore: RatingDraftStore? = nil,
         pushInbox: AppPushInbox? = nil, isReady: Bool = true,
         searchViewModel: MovieSearchViewModel? = nil,
         clubHomeModel: ClubHomeModel? = nil,
         ratingDraftCatalog: RatingDraftCatalogModel? = nil,
         statsViewModel: StatsViewModel? = nil,
         statsPersonDetailsModel: StatsPersonDetailsModel? = nil,
         yearInReviewClock: YearInReviewClock? = nil,
         pushServices: AppPushNavigationServices? = nil,
         onLocalSetup: @escaping AppStartupPresentation.Completion = {},
         onRefresh: @escaping @MainActor () async -> Void = {}) {
        // Resolve the existing live fallback once, at this ownership boundary.
        let resolvedDraftStore = draftStore ?? ratingDraftCatalog?.store ?? .shared
        precondition(ratingDraftCatalog == nil || ratingDraftCatalog?.store === resolvedDraftStore,
                     "Shell and catalog must use the same draft owner")
        _navigation = StateObject(wrappedValue: shellState ?? AppShellState())
        _clubHomeModel = StateObject(wrappedValue: clubHomeModel ?? ClubHomeModel())
        _ratingDraftCatalog = StateObject(wrappedValue: ratingDraftCatalog ?? RatingDraftCatalogModel(store: resolvedDraftStore))
        _searchViewModel = StateObject(wrappedValue: searchViewModel ?? MovieSearchViewModel(existingWatched: []))
        self.draftStore = resolvedDraftStore
        self.pushInbox = pushInbox ?? .shared
        self.isReady = isReady
        self.onLocalSetup = onLocalSetup
        self.onRefresh = onRefresh
        self.pushServices = pushServices
        self.statsViewModel = statsViewModel
        self.statsPersonDetailsModel = statsPersonDetailsModel
        self.yearInReviewClock = yearInReviewClock ?? .live
    }

    var onboarding: ContentOnboarding.State {
        ContentOnboarding.makeState(movieStore: movieStore, userStore: userStore)
    }

    var body: some View {
        shellTabs
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if reminderRecovery != nil {
                    MovieNightReminderRecoveryView(
                        groupIsSelected: movieStore.currentGroupId == reminderRecovery?.payload.groupID,
                        choose: chooseReminderProfile, reopen: reopenPersonalReminder,
                        cancel: { reminderRecovery = nil })
                }
            }
            .environment(\.appShellContextAction, contextAction)
            .environment(\.appNavigation, navigationAction)
            .environment(\.movieNightRatingAction, MovieNightRatingAction { route in openMovieNightRating(route) })
            .environment(\.movieNightPollResultAction, MovieNightPollResultAction { route in openMovieNightPollResult(route) })
            .environment(\.movieNightFilmPollLinkAction, MovieNightFilmPollLinkAction { route in openMovieNightFilmPollLink(route) })
            .environment(\.movieNightPresentationDate, clubHomeModel.snapshot?.generatedAt)
            .environment(\.appRatingHandoff, ratingHandoff)
            .environment(\.movieRatingContinuation, ratingContinuationAction)
            .environment(\.appContextTransition, contextTransitionAction)
            .environment(\.clubActivityModel, activityModel)
            .environmentObject(clubHomeModel)
            .environmentObject(ratingDraftCatalog)
            .environment(\.clubRatingDraftSource,
                         ClubRatingDraftSource(catalog: ratingDraftCatalog, movieStore: movieStore))
            .sheet(item: $navigation.presentation, onDismiss: sheetDidDismiss) { presentation in
                presentedView(presentation)
                    .environment(\.appShellContextAction, nil)
                    .environment(\.appNavigation, navigationAction)
                    .environment(\.movieNightRatingAction, MovieNightRatingAction { route in openMovieNightRating(route) })
                    .environment(\.movieNightPollResultAction, MovieNightPollResultAction { route in openMovieNightPollResult(route) })
                    .environment(\.movieNightFilmPollLinkAction, MovieNightFilmPollLinkAction { route in openMovieNightFilmPollLink(route) })
                    .environment(\.movieNightPresentationDate, clubHomeModel.snapshot?.generatedAt)
                    .environment(\.appRatingHandoff, ratingHandoff)
                    .environment(\.movieRatingContinuation, ratingContinuationAction)
                    .environment(\.appContextTransition, contextTransitionAction)
                    .appShellUITestSettingsAction { navigationAction(.settings) }
                    .appShellUITestStartupStatus(pushInbox: pushInbox)
                    .onAppear { lastPresentation = presentation }
            }
            .onAppear(perform: appear)
            .alert(ratingContinuation.completionMessage == nil ? "Aktion nicht mehr verfügbar" : "Bewertungsdurchlauf abgeschlossen", isPresented: Binding(
                get: { navigation.feedbackMessage != nil || ratingContinuation.completionMessage != nil },
                set: {
                    if !$0 {
                        navigation.feedbackMessage = nil
                        ratingContinuation.completionMessage = nil
                    }
                }
            )) {
                Button("OK", role: .cancel) {
                    navigation.feedbackMessage = nil
                    ratingContinuation.completionMessage = nil
                }
            } message: {
                Text(ratingContinuation.completionMessage ?? navigation.feedbackMessage ?? "Bitte öffne die Aktion erneut im Club.")
                    .accessibilityIdentifier(ratingContinuation.completionMessage == nil
                        ? "shell.navigation.unavailable" : "rating.continuation.complete")
            }
            .onDisappear(perform: disappear)
            .onChange(of: isReady) { _, _ in coordinateStartup() }
            .onChange(of: hasSeenQuickStart) { _, _ in coordinateStartup() }
            .onChange(of: quickStartCoordinator.owner) { _, _ in coordinateStartup() }
            .onChange(of: navigation.pendingIntent) { _, command in consume(command) }
            .onChange(of: movieStore.ratingWriteContext) { _, context in contextChanged(context) }
            .onChange(of: onboarding) { _, state in ContentOnboarding.updateCompletionFlagIfNeeded(for: state) }
            .onChange(of: pushInbox.revision) { _, _ in drainPushInbox() }
            .onChange(of: movieNightStore.isLoaded) { _, _ in drainPushInbox() }
            .onChange(of: movieNightStore.localPersistenceError) { _, _ in drainPushInbox() }
            .onReceive(NotificationCenter.default.publisher(for: .pushDeepLinkRequested)) { _ in drainPushInbox() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .background {
                    navigation.yearInReviewOpening?.model?.setStoryBackgrounded(true)
                } else if phase == .active {
                    refreshLocalTime(resuming: true)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in refreshLocalTime() }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in refreshLocalTime() }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in refreshLocalTime() }
            .environment(\.posterImageScope,
                         clubHomeModel.posterImageScope(movieStore: movieStore, userStore: userStore))
    }

}
