#if DEBUG
import Foundation
internal import SwiftUI

/// Exercises AppShellView itself, including its actual feature/navigation hosts.
@MainActor
struct AppShellUITestFixtureRoot: View {
    var body: some View {
        if ProcessInfo.processInfo.arguments.contains("-tmc-performance") {
            PerformanceSessionRoot()
        } else {
            AppShellUITestContent()
        }
    }
}

@MainActor
struct AppShellUITestContent: View {
    @StateObject private var fixture: AppShellUITestFixture
    @StateObject private var artwork = AppShellUITestArtwork()
    @StateObject private var avatars = AppShellUITestAvatars()
    @StateObject private var startup: AppShellUITestStartupControl
    @State private var calendarPrepared = false

    init(performance: PerformanceRun? = nil) {
        _fixture = StateObject(wrappedValue: AppShellUITestFixture(performance: performance))
        _startup = StateObject(wrappedValue: AppShellUITestStartupControl(performance: performance))
    }

    var body: some View {
        VStack(spacing: 0) {
            if let run = fixture.performance {
                PerformanceControls(run: run, shell: fixture.shellState)
            } else if AppShellUITestPlanningData.usesCalendarViewport {
                AppShellUITestCalendarPanel(fixture: fixture, prepared: calendarPrepared)
            } else {
                AppShellUITestPanel(fixture: fixture, artwork: artwork,
                                    avatars: avatars, startup: startup)
            }
            shell
        }
        .task {
            await fixture.prepareAcceptanceTesting()
            await fixture.prepareClubData()
            await fixture.preparePlanningRevisionTesting()
            if AppShellUITestPlanningData.usesCalendarViewport {
                calendarPrepared = fixture.planningRevisionFixturePrepared
            }
            await fixture.prepareRefreshTesting()
            await fixture.personalReminders?.prepare()
        }
        .onReceive(fixture.refreshCoordinator.$lastResult) { fixture.updateRefreshStatus($0) }
        .onChange(of: fixture.movieStore.ratingWriteContext) { _, context in
            fixture.userStore.activate(context: context)
            fixture.movieNightStore.activate(context: context)
            fixture.refreshCoordinator.contextDidChange(context)
        }
        .onReceive(fixture.movieStore.$currentGroupId) { groupID in
            // The context observer activates members after the ID didSet.
            guard fixture.performance == nil, !AppShellUITestConfiguration.restoresLaunchSelection,
                  !AppShellUITestReminders.isEnabled else { return }
            if fixture.userStore.currentGroupId != groupID {
                if AppShellUITestConfiguration.usesAcceptanceData {
                    fixture.userStore.activate(context: fixture.movieStore.ratingWriteContext)
                    return
                }
                fixture.userStore.currentGroupId = groupID
                fixture.userStore.users = AppShellUITestFixture.members
                fixture.userStore.selectedUser = AppShellUITestFixture.members[0]
            }
        }
    }

    private var shell: some View {
        AppStartupPresentationHost(presentation: startup.presentation,
                                   reduceMotionOverride: false) { isReleased, shellDidMount in
            AppShellUITestStage(fixture: fixture, artwork: artwork, avatars: avatars,
                                isReleased: isReleased, shellDidMount: shellDidMount)
        }
    }
}
#endif
