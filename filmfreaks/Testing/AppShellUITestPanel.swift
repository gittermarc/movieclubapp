#if DEBUG
import Foundation
internal import SwiftUI

@MainActor
struct AppShellUITestPanel: View {
    @ObservedObject var fixture: AppShellUITestFixture
    let artwork: AppShellUITestArtwork
    let avatars: AppShellUITestAvatars
    let startup: AppShellUITestStartupControl

    var body: some View {
        VStack(spacing: 2) {
            if let error = fixture.preparationError {
                Text(error).accessibilityIdentifier("shell.fixture.error")
            } else if fixture.clubDataReady {
                Text("Isolierte produktive Shell").accessibilityIdentifier("shell.fixture.ready")
                    .accessibilityValue(Text(verbatim: AppShellUITestConfiguration.settingsCinemaPreset == nil
                        ? "" : fixture.displaySettings.surfaceStyle.rawValue))
            } else {
                Text("Club-Testdaten werden geladen").accessibilityIdentifier("shell.fixture.preparing")
            }
            if let error = fixture.continuationPreparationError {
                Text(error).accessibilityIdentifier("shell.fixture.drafts.error")
            }
            Text(fixture.storeIdentity).accessibilityIdentifier("shell.fixture.storeIdentity")
                .font(.system(size: 6))
            if let reminders = fixture.personalReminders {
                AppShellUITestReminderStatus(reminders: reminders)
                if AppShellUITestConfiguration.holdsReminderRead {
                    AppShellUITestReminderReadControls(gate: fixture.reminderRead)
                }
            }
            if AppShellUITestConfiguration.usesAcceptanceData {
                AppShellUITestAcceptanceControls(fixture: fixture)
            }
            if ClubRatingDraftUITestData.isEnabled {
                ClubRatingDraftUITestStatus(catalog: fixture.continuationCatalog)
            }
            AppShellUITestStatusView(movieStore: fixture.movieStore, userStore: fixture.userStore,
                                     shellState: fixture.shellState, pushInbox: fixture.pushInbox)
            if AppShellUITestConfiguration.holdsStartupCompletion {
                AppShellUITestStartupControls(presentation: startup.presentation,
                    fixtureIsReady: fixture.isReady, release: startup.release)
            }
            HStack(spacing: 3) {
                Text("\(fixture.detailInstances.count)").accessibilityIdentifier("shell.fixture.detailInstanceCount")
                Text("\(fixture.detailPeakCount)").accessibilityIdentifier("shell.fixture.detailPeakCount")
                Text("\(fixture.pushEnqueueCount)").accessibilityIdentifier("shell.fixture.pushEnqueueCount")
                Text("\(fixture.pushRefreshCount)").accessibilityIdentifier("shell.fixture.pushRefreshCount")
                Text(fixture.forcedWidth.map { String(Int($0)) } ?? "window")
                    .accessibilityIdentifier("shell.fixture.width")
            }
            .font(.system(size: 5))
            if AppShellUITestConfiguration.appRefreshScenario != nil {
                refreshStatus
            }
            if AppShellUITestConfiguration.usesClubHomeData {
                Text("\(fixture.coordinatedRefreshCount)")
                    .font(.system(size: 5))
                    .accessibilityIdentifier("shell.fixture.refreshCount")
                Text(fixture.clubReadState).font(.system(size: 5))
                    .accessibilityIdentifier("shell.fixture.club.read-state")
            }
            if AppShellUITestConfiguration.clubArtworkScenario != nil {
                AppShellUITestArtworkControls(artwork: artwork)
            }
            if AppShellUITestConfiguration.clubAvatarScenario != nil {
                AppShellUITestAvatarControls(avatars: avatars, onChange: fixture.changeClubAvatar)
            }
            if AppShellUITestConfiguration.probesClubLayout {
                AppShellUITestClubLayoutControls(fixture: fixture)
            }
            if let clock = fixture.movieNightClock {
                AppShellUITestMovieNightControls(clock: clock, refresh: fixture.clubHomeModel.refresh)
            }
            if AppShellUITestCompletionControl.isEnabled {
                AppShellUITestCompletionStatus(movies: fixture.movieStore, nights: fixture.movieNightStore)
                AppShellUITestCompletionControls(control: fixture.completionControl,
                    openCalendar: { fixture.shellState.request(.calendar) })
            }
            if let progress = fixture.discoveryProgress {
                AppShellUITestDiscoveryProgressControls(source: progress)
            }
            if AppShellUITestPlanningData.isEnabled {
                AppShellUITestPlanningControls(fixture: fixture)
            }
            if let progress = fixture.statsProgress {
                AppShellUITestStatsProgressControls(source: progress, display: fixture.displaySettings)
            }
            AppShellUITestActionStrip(fixture: fixture)
        }
        .font(.caption2)
        .padding(4)
        .background(.bar)
        .accessibilityElement(children: .contain)
    }

    private var refreshStatus: some View {
        HStack(spacing: 2) {
            Text(fixture.refreshStatus).accessibilityIdentifier("shell.fixture.refresh.status")
            Text("\(fixture.coordinatedRefreshCount)").accessibilityIdentifier("shell.fixture.refresh.discoveryCount")
            Text("\(fixture.completedDomainRefreshCount)").accessibilityIdentifier("shell.fixture.refresh.completedCount")
            Text("\(fixture.activeMovieReadCount)").accessibilityIdentifier("shell.fixture.refresh.activeReads")
            Text("\(fixture.peakMovieReadCount)").accessibilityIdentifier("shell.fixture.refresh.peakReads")
            Text("\(fixture.retryRatingsCount)").accessibilityIdentifier("shell.fixture.refresh.retryRatingsCount")
            Text("\(fixture.completedPullRefreshCount)").accessibilityIdentifier("shell.fixture.refresh.completedPullCount")
        }
        .font(.system(size: 5))
    }
}
#endif
