#if DEBUG
import Foundation
internal import SwiftUI

@MainActor
struct AppShellUITestStage: View {
    @ObservedObject var fixture: AppShellUITestFixture
    let artwork: AppShellUITestArtwork
    let avatars: AppShellUITestAvatars
    let isReleased: Bool
    let shellDidMount: AppStartupPresentation.Completion

    private var testCalendar: Calendar {
        #if targetEnvironment(simulator)
        if let session = fixture.exportSession { return session.calendar }
        #endif
        let usesClubTime = fixture.performance != nil || AppShellUITestReminders.isEnabled
            || fixture.recommendations != nil || AppShellUITestConfiguration.usesBacklogTaste
            || AppShellUITestConfiguration.clubCinemaPreset != nil
        return fixture.yearInReview?.calendar ?? fixture.movieNightClock?.calendar
            ?? (usesClubTime ? AppShellUITestClubData.calendar : .current)
    }

    var body: some View {
        // Resolve the test clock once without conditionally wrapping the entire shell.
        let calendar = testCalendar
        AppShellUITestMountedShell(fixture: fixture, isReleased: isReleased, shellDidMount: shellDidMount)
            .environment(\.appShellUITestRecommendations, fixture.recommendations)
            .environment(\.clubRatingDraftUITestActions, ClubRatingDraftUITestData.isEnabled
                ? ClubRatingDraftUITestActions(fixture: fixture) : nil)
            .environment(\.movieNightCompletion,
                AppShellUITestCompletionControl.isEnabled || AppShellUITestReminders.isEnabled
                    || AppShellUITestConfiguration.usesAcceptanceData || AppShellUITestPlanningData.usesCalendarViewport
                    || AppShellUITestConfiguration.usesNightRecommendations
                    ? fixture.movieNightCompletion : nil)
            .environment(\.movieNightPlanningAccess, fixture.planningAccess)
            .environment(\.movieNightReminderServices, fixture.personalReminders?.services)
            .environment(\.movieNightReminderOpening, fixture.personalReminders?.owner)
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .modifier(AppShellUITestClubPresentation(fixture: fixture))
            .environmentObject(NetworkMonitor.shared)
            .environment(\.cachedImageClient, fixture.performance?.caches.imageClient ?? artwork.client)
            #if targetEnvironment(simulator)
            .environment(\.nightThemeCalendarTrace, fixture.nightThemeCalendarTrace)
            .environment(\.yearInReviewImageClient, fixture.yearPosters?.client ?? .empty)
            .environment(\.yearInReviewCoverPolicy, fixture.yearPosters?.cover?.policy ?? .denied)
            #else
            .environment(\.yearInReviewImageClient, .empty)
            #endif
            .environment(\.memberAvatarImageClient, avatars.client)
            .environment(\.appRefreshAction, { reason, context in
                await fixture.requestRefresh(reason, context: context)
            })
            .environment(\.appShellUITestRefreshGate, fixture.refreshGate)
            .defaultAppStorage(AppShellUITestConfiguration.defaults)
            .environment(\.appShellUITestControls, AppShellUITestControlsActions(
                openActivity: fixture.openFixtureActivity,
                openDiscover: { fixture.shellState.request(.discover(focusSearch: false)) },
                enqueuePush: fixture.enqueueEditorPush,
                toggleDraftFailure: fixture.toggleDraftFailure,
                failsDraftWrites: fixture.failsDraftWrites,
                draftWriteHeld: fixture.draftWriteHeld,
                makeNarrow: { fixture.forcedWidth = 540 },
                makeWide: { fixture.forcedWidth = nil },
                releaseDraftOperations: fixture.releaseDraftOperations,
                releasePushRefresh: fixture.releasePushRefresh,
                removeMovie: fixture.removeClubMovie,
                reportMovieDetail: fixture.reportDetailInstance,
                acceptanceShell: AppShellUITestConfiguration.usesAcceptanceData ? fixture.shellState : nil,
                detailCount: fixture.detailInstances.count
            ))
    }
}

/// Keep the domain stores and the production shell mounted while startup advances.
@MainActor
private struct AppShellUITestMountedShell: View {
    @ObservedObject var fixture: AppShellUITestFixture
    let isReleased: Bool
    let shellDidMount: AppStartupPresentation.Completion

    var body: some View {
        AppShellView(shellState: fixture.shellState, draftStore: fixture.draftStore,
                     pushInbox: fixture.pushInbox, isReady: fixture.isReady && isReleased,
                     searchViewModel: fixture.searchViewModel, clubHomeModel: fixture.clubHomeModel,
                     ratingDraftCatalog: ClubRatingDraftUITestData.isEnabled ? fixture.continuationCatalog : nil,
                     statsViewModel: fixture.statsViewModel, statsPersonDetailsModel: fixture.statsPersonDetailsModel,
                     yearInReviewClock: fixture.yearInReview?.clock ?? .live,
                     pushServices: AppShellUITestReminders.isEnabled ? nil : fixture.pushServices,
                     onLocalSetup: shellDidMount,
                     onRefresh: fixture.refreshForTesting)
            #if targetEnvironment(simulator)
            .environment(\.collectionExportDependencies, fixture.clubDataReady ? fixture.exportSession?.dependencies : nil)
            .environment(\.collectionExportSharePresenter,
                         fixture.clubDataReady ? fixture.exportSession?.receiver?.presenter : nil)
            .environment(\.yearInReviewSharePresenter, fixture.yearInReview == nil ? nil : .localReceiver)
            #endif
            .frame(maxWidth: fixture.forcedWidth)
            .frame(maxWidth: .infinity)
            .environmentObject(fixture.movieStore)
            .environmentObject(fixture.userStore)
            .environmentObject(fixture.movieNightStore)
            .environmentObject(fixture.goalsStore)
            .environmentObject(fixture.groupStore)
            .environmentObject(fixture.movieFeedback.store)
            .overlay(alignment: .topLeading) {
                if AppShellUITestConfiguration.clubCinemaPreset != nil || AppShellUITestLibraryData.requested != nil
                    || AppShellUITestConfiguration.nightCinemaPreset != nil || fixture.searchThemeTrace != nil
                    || AppShellUITestConfiguration.testsDisplayPersistence {
                    AppShellUITestClubPaletteProbe()
                }
            }
            .movieClubAppearance(fixture.displaySettings)
    }
}
#endif
