internal import SwiftUI

/// Window-owned navigation over the single app-owned set of domain stores.
@MainActor
struct AppShellView: View {
    @EnvironmentObject var movieStore: MovieStore
    @EnvironmentObject var movieNightStore: MovieNightStore
    @EnvironmentObject var userStore: UserStore
    @EnvironmentObject var groupStore: CloudKitGroupStore
    @EnvironmentObject var displaySettings: DisplaySettings
    @StateObject var navigation: AppShellState
    @StateObject var ratingHandoff = AppRatingHandoffCoordinator()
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
    let draftStore: RatingDraftStore?
    let isReady: Bool

    init(shellState: AppShellState? = nil, draftStore: RatingDraftStore? = nil,
         pushInbox: AppPushInbox = .shared, isReady: Bool = true,
         searchViewModel: MovieSearchViewModel? = nil) {
        _navigation = StateObject(wrappedValue: shellState ?? AppShellState())
        _searchViewModel = StateObject(wrappedValue: searchViewModel ?? MovieSearchViewModel(existingWatched: []))
        self.draftStore = draftStore
        self.pushInbox = pushInbox
        self.isReady = isReady
    }

    var onboarding: ContentOnboarding.State {
        ContentOnboarding.makeState(movieStore: movieStore, userStore: userStore)
    }

    var body: some View {
        shellTabs
            .safeAreaInset(edge: .top, spacing: 0) {
                contextHeader
                    .padding(.bottom, 6)
                    .background(.bar)
            }
            .environment(\.appNavigation, navigationAction)
            .environment(\.appRatingHandoff, ratingHandoff)
            .environment(\.appContextTransition, contextTransitionAction)
            .sheet(item: $navigation.presentation, onDismiss: sheetDidDismiss) { presentation in
                presentedView(presentation)
                    .environment(\.appNavigation, navigationAction)
                    .environment(\.appRatingHandoff, ratingHandoff)
                    .environment(\.appContextTransition, contextTransitionAction)
                    .onAppear { lastPresentation = presentation }
            }
            .onAppear(perform: appear)
            .onDisappear(perform: disappear)
            .onChange(of: isReady) { _, _ in coordinateStartup() }
            .onChange(of: hasSeenQuickStart) { _, _ in coordinateStartup() }
            .onChange(of: quickStartCoordinator.owner) { _, _ in coordinateStartup() }
            .onChange(of: navigation.pendingIntent) { _, command in consume(command) }
            .onChange(of: movieStore.ratingWriteContext) { _, context in contextChanged(context) }
            .onChange(of: onboarding) { _, state in ContentOnboarding.updateCompletionFlagIfNeeded(for: state) }
            .onChange(of: pushInbox.revision) { _, _ in drainPushInbox() }
            .onReceive(NotificationCenter.default.publisher(for: .pushDeepLinkRequested)) { _ in drainPushInbox() }
    }

}
