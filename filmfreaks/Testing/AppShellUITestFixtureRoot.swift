#if DEBUG
import Foundation
internal import SwiftUI

/// Exercises AppShellView itself, including its actual feature/navigation hosts.
@MainActor
struct AppShellUITestFixtureRoot: View {
    var body: some View {
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("-tmc-year-review-measure") {
            YearReviewMeasurementRoot()
        } else if ProcessInfo.processInfo.arguments.contains("-tmc-discovery-measure") {
            DiscoveryMeasurementRoot()
        } else {
            ordinary
        }
        #else
        ordinary
        #endif
    }

    @ViewBuilder private var ordinary: some View {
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
            } else if AppShellUITestConfiguration.usesExport {
                #if targetEnvironment(simulator)
                if let session = fixture.exportSession {
                    AppShellUITestExportControls(fixture: fixture, session: session, shell: fixture.shellState)
                }
                #endif
            } else if fixture.yearInReview != nil {
                AppShellUITestYearInReviewControls(fixture: fixture, shell: fixture.shellState)
            } else if let recommendations = fixture.recommendations {
                AppShellUITestSearchPanel(fixture: fixture)
                AppShellUITestRecommendationControls(source: recommendations,
                    search: fixture.searchViewModel, movies: fixture.movieStore)
                if AppShellUITestConfiguration.probesRecommendationFeedback {
                    AppShellUITestFeedbackProbe(store: fixture.movieFeedback.store)
                }
                if AppShellUITestConfiguration.usesRecommendationJourney {
                    AppShellUITestRecommendationJourneyControls(fixture: fixture,
                        movies: fixture.movieStore, nights: fixture.movieNightStore)
                }
            } else if AppShellUITestPlanningData.usesCalendarViewport {
                AppShellUITestCalendarPanel(fixture: fixture, prepared: calendarPrepared)
            } else if usesSearchPanel {
                AppShellUITestSearchPanel(fixture: fixture)
            } else if AppShellUITestLibraryData.requested != nil {
                AppShellUITestLibraryPanel(fixture: fixture, display: fixture.displaySettings)
            } else if AppShellUITestConfiguration.clubCinemaPreset != nil {
                AppShellUITestClubThemePanel(fixture: fixture, display: fixture.displaySettings,
                    shell: fixture.shellState, artwork: artwork)
            } else if AppShellUITestConfiguration.isEnabled,
                      AppShellUITestConfiguration.probesClubLayout,
                      ProcessInfo.processInfo.arguments.contains("-shell-ui-night-viewport") {
                AppShellUITestNightPanel(fixture: fixture)
            } else if AppShellUITestConfiguration.isEnabled,
                      ProcessInfo.processInfo.arguments.contains("-shell-ui-scroll-viewport") {
                // Only the harness changes size. The sibling shell and all its
                // destinations keep the requested accessibility text size.
                AppShellUITestPanel(fixture: fixture, artwork: artwork,
                                    avatars: avatars, startup: startup)
                    .dynamicTypeSize(.medium)
            } else {
                AppShellUITestPanel(fixture: fixture, artwork: artwork,
                                    avatars: avatars, startup: startup)
            }
            #if targetEnvironment(simulator)
            if AppShellUITestConfiguration.nightCinemaPreset != nil {
                AppShellUITestNightThemeControls(fixture: fixture)
            }
            if let trace = fixture.searchThemeTrace {
                AppShellUITestSearchThemeControls(fixture: fixture, trace: trace)
            }
            #endif
            shell
        }
        .task {
            #if targetEnvironment(simulator)
            if let session = fixture.exportSession {
                await session.prepare(fixture)
                return
            }
            #endif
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
            guard fixture.performance == nil, fixture.recommendations == nil,
                  !AppShellUITestConfiguration.usesExport,
                  !AppShellUITestConfiguration.restoresLaunchSelection,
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

    private var usesSearchPanel: Bool {
        guard AppShellUITestConfiguration.isEnabled else { return false }
        let flags = ProcessInfo.processInfo.arguments
        // The rotation test uses the standard empty search fixture, without
        // activating discovery refinement data or changing the keyboard.
        return flags.contains("-shell-ui-keyboard-viewport")
            || (AppShellUITestDiscoveryData.isEnabled && flags.contains("-shell-ui-search-viewport"))
    }

    private var shell: some View {
        AppStartupPresentationHost(presentation: startup.presentation,
                                   reduceMotionOverride: false) { isReleased, shellDidMount in
            AppShellUITestStage(fixture: fixture, artwork: artwork, avatars: avatars,
                                isReleased: isReleased, shellDidMount: shellDidMount)
        }
    }
}

/// The narrow movie-night cases need this reduced set of probes.
/// The real shell keeps its own Dynamic Type, context header and tab bar.
@MainActor
private struct AppShellUITestNightPanel: View {
    @ObservedObject var fixture: AppShellUITestFixture

    var body: some View {
        VStack(spacing: 2) {
            HStack {
                if let error = fixture.preparationError ?? fixture.continuationPreparationError {
                    Text(error).accessibilityIdentifier("shell.fixture.error")
                } else if fixture.clubDataReady {
                    Text("Isolierte produktive Shell").accessibilityIdentifier("shell.fixture.ready")
                } else {
                    Text("Club-Testdaten werden geladen").accessibilityIdentifier("shell.fixture.preparing")
                }
                Text(fixture.forcedWidth.map { String(Int($0)) } ?? "window")
                    .accessibilityIdentifier("shell.fixture.width")
                Text("\(fixture.coordinatedRefreshCount)")
                    .accessibilityIdentifier("shell.fixture.refreshCount")
            }
            .font(.system(size: 6))
            AppShellUITestStatusView(movieStore: fixture.movieStore, userStore: fixture.userStore,
                                     shellState: fixture.shellState, pushInbox: fixture.pushInbox)
            AppShellUITestCompletionStatus(movies: fixture.movieStore, nights: fixture.movieNightStore)
            AppShellUITestActionStrip(fixture: fixture)
        }
        .font(.caption2)
        .padding(4)
        .background(.bar)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("shell.fixture.night.panel")
    }
}

/// Keep the test controls outside the search viewport. Dynamic Type on the
/// adjacent shell, including its context, search header and results, is unchanged.
@MainActor
private struct AppShellUITestSearchPanel: View {
    @ObservedObject var fixture: AppShellUITestFixture

    var body: some View {
        VStack(spacing: 1) {
            if let error = fixture.preparationError ?? fixture.continuationPreparationError {
                Text(error).accessibilityIdentifier("shell.fixture.error")
            } else if fixture.clubDataReady {
                Text("Isolierte produktive Shell").accessibilityIdentifier("shell.fixture.ready")
            } else {
                Text("Club-Testdaten werden geladen").accessibilityIdentifier("shell.fixture.preparing")
            }
            AppShellUITestStatusView(movieStore: fixture.movieStore, userStore: fixture.userStore,
                                     shellState: fixture.shellState, pushInbox: fixture.pushInbox)
        }
        .font(.system(size: 6))
        .lineLimit(1)
        .frame(maxWidth: .infinity)
        .frame(height: 26)
        .background(.bar)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("shell.fixture.search.panel")
    }
}

/// Observe only the shell owner's confirmed snapshot. A missing file and a
/// persisted empty list must remain distinguishable after a process restart.
@MainActor
private struct AppShellUITestFeedbackProbe: View {
    @ObservedObject var store: MovieFeedbackStore

    private var status: String {
        guard store.context != nil, store.state.phase == .ready,
              let snapshot = store.state.snapshot else { return "pending" }
        return snapshot.exists ? "saved-\(snapshot.entries.count)" : "missing"
    }

    var body: some View {
        Text(verbatim: status)
            .font(.system(size: 6))
            .lineLimit(1)
            .accessibilityIdentifier("shell.fixture.recommendations.feedback")
    }
}
#endif
