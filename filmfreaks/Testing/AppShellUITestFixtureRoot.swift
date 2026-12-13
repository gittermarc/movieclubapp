#if DEBUG
internal import SwiftUI

/// Exercises AppShellView itself, including its actual feature/navigation hosts.
@MainActor
struct AppShellUITestFixtureRoot: View {
    @StateObject private var fixture = AppShellUITestFixture()
    @StateObject private var artwork = AppShellUITestArtwork()
    @StateObject private var avatars = AppShellUITestAvatars()
    @StateObject private var startup = AppShellUITestStartupControl()

    var body: some View {
        VStack(spacing: 0) {
            fixtureControls
            shell
        }
        .task {
            await fixture.prepareAcceptanceTesting()
            await fixture.prepareClubData()
            await fixture.preparePlanningRevisionTesting()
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
            guard !AppShellUITestConfiguration.restoresLaunchSelection, !AppShellUITestReminders.isEnabled else { return }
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
            AppShellView(shellState: fixture.shellState, draftStore: fixture.draftStore,
                         pushInbox: fixture.pushInbox, isReady: fixture.isReady && isReleased,
                         searchViewModel: fixture.searchViewModel, clubHomeModel: fixture.clubHomeModel,
                         ratingDraftCatalog: ClubRatingDraftUITestData.isEnabled ? fixture.continuationCatalog : nil,
                         statsViewModel: fixture.statsViewModel, statsPersonDetailsModel: fixture.statsPersonDetailsModel,
                         pushServices: AppShellUITestReminders.isEnabled ? nil : fixture.pushServices,
                         onLocalSetup: shellDidMount,
                         onRefresh: fixture.refreshForTesting)
                .frame(maxWidth: fixture.forcedWidth)
                .frame(maxWidth: .infinity)
                .environmentObject(fixture.movieStore)
                .environmentObject(fixture.userStore)
                .environmentObject(fixture.movieNightStore)
                .environmentObject(fixture.goalsStore)
                .environmentObject(fixture.groupStore)
                .environmentObject(fixture.displaySettings)
                .environment(\.clubRatingDraftUITestActions, ClubRatingDraftUITestData.isEnabled
                    ? ClubRatingDraftUITestActions(fixture: fixture) : nil)
                .environment(\.movieNightCompletion,
                    AppShellUITestCompletionControl.isEnabled || AppShellUITestReminders.isEnabled
                        || AppShellUITestConfiguration.usesAcceptanceData
                        ? fixture.movieNightCompletion : nil)
                .environment(\.movieNightPlanningAccess, fixture.planningAccess)
                .environment(\.movieNightReminderServices, fixture.personalReminders?.services)
                .environment(\.movieNightReminderOpening, fixture.personalReminders?.owner)
                .environment(\.locale, AppShellUITestConfiguration.usesLocalGermanPresentation ? Locale(identifier: "de_DE") : .current)
                .environment(\.calendar, AppShellUITestReminders.isEnabled ? AppShellUITestClubData.calendar : .current)
                .environment(\.timeZone, AppShellUITestReminders.isEnabled ? AppShellUITestClubData.calendar.timeZone : .current)
                .modifier(AppShellUITestClubPresentation(fixture: fixture))
                .modifier(AppShellUITestMovieNightEnvironment(clock: fixture.movieNightClock))
                .environmentObject(NetworkMonitor.shared)
                .environment(\.cachedImageClient, artwork.client)
                .environment(\.memberAvatarImageClient, avatars.client)
                .environment(\.appRefreshAction, { reason, context in
                    await fixture.requestRefresh(reason, context: context)
                })
                .environment(\.appShellUITestRefreshRelease, fixture.refreshGate.release)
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
                    reportMovieDetail: fixture.reportDetailInstance
                ))
        }
    }

    private var fixtureControls: some View {
        VStack(spacing: 2) {
            if let error = fixture.preparationError {
                Text(error).accessibilityIdentifier("shell.fixture.error")
            } else if fixture.clubDataReady {
                Text("Isolierte produktive Shell").accessibilityIdentifier("shell.fixture.ready")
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
                AppShellUITestStatsProgressControls(source: progress)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    control("Bereit", id: "ready") { fixture.isReady = true }
                    control("Gruppe wechseln", id: "group", action: fixture.switchGroup)
                    control("Profil wechseln", id: "profile", action: fixture.switchProfile)
                    control("Push", id: "push", action: fixture.enqueuePush)
                    control("Bewerten", id: "rating", action: fixture.openRating)
                    control("Film", id: "movie") { fixture.shellState.request(.movie(AppShellUITestFixture.movieID)) }
                    if ProcessInfo.processInfo.arguments.contains("-shell-ui-movie-column-feedback") {
                        // Simulate native column feedback through the exact production binding.
                        control("Native Listenrückmeldung", id: "movies.sidebar") {
                            fixture.shellState.movieCompactColumnBinding(
                                context: fixture.movieStore.ratingWriteContext
                            ).wrappedValue = .sidebar
                        }
                    }
                    control("Schmal", id: "resize.compact") { fixture.forcedWidth = 540 }
                    control("Fensterbreite", id: "resize.wide") { fixture.forcedWidth = nil }
                    control("Film entfernen", id: "remove-movie", action: fixture.removeClubMovie)
                    control("Testfilm wiederherstellen", id: "restore-movie", action: fixture.restoreFixtureMovie)
                    control("Push-Refresh freigeben", id: "push-refresh.release", action: fixture.releasePushRefresh)
                    control("Offene Bewertungen", id: "missing") { fixture.shellState.request(.moviesMissingOwnRatings) }
                    control("Timeline", id: "timeline") { fixture.shellState.request(.statistics(.timeline)) }
                    control("Ziele", id: "goals") { fixture.shellState.request(.statistics(.goals)) }
                    control("Geschmack", id: "taste") { fixture.shellState.request(.statistics(.tasteDynamics)) }
                    if AppShellUITestConfiguration.usesClubHomeData { clubControls }
                    if ClubRatingDraftUITestData.isEnabled { ClubRatingDraftUITestControls(fixture: fixture) }
                    if AppShellUITestConfiguration.appRefreshScenario != nil { refreshControls }
                }
            }
            .accessibilityIdentifier("shell.fixture.controls")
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

    @ViewBuilder
    private var refreshControls: some View {
        control("Verbindung wiederherstellen", id: "refresh.reconnect", action: fixture.reconnectForTesting)
        control("Account verfügbar", id: "refresh.accountReady", action: fixture.accountReadyForTesting)
        control("Aktualisierung anhalten", id: "refresh.hold", action: fixture.refreshGate.hold)
        control("Aktualisierung freigeben", id: "refresh.release", action: fixture.refreshGate.release)
        control("App aktivieren", id: "refresh.activate") {
            Task { _ = await fixture.requestRefresh(.appActivation, context: fixture.movieStore.ratingWriteContext) }
        }
        control("Wiederholen", id: "refresh.retry") {
            Task { _ = await fixture.requestRefresh(.settingsRetry, context: fixture.movieStore.ratingWriteContext) }
        }
    }

    @ViewBuilder
    private var clubControls: some View {
        control("Profil abwählen", id: "club.no-profile") { fixture.userStore.selectedUser = nil }
        control("Bewertung merken", id: "club.capture-rating", action: fixture.captureClubRating)
        control("Termin merken", id: "club.capture-night", action: fixture.captureClubNight)
        control("Film entfernen", id: "club.remove-movie", action: fixture.removeClubMovie)
        control("Termin entfernen", id: "club.remove-night", action: fixture.removeClubNight)
        control("Gemerkten Auftrag öffnen", id: "club.execute", action: fixture.executeCapturedClubAction)
        control("Termine leeren", id: "club.no-night", action: fixture.clearClubNights)
        control("Lesestand merken", id: "club.read-baseline", action: fixture.captureClubReadBaseline)
        control("Lesestand vergleichen", id: "club.read-compare", action: fixture.compareClubReadEvidence)
    }

    private func control(_ title: String, id: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action).buttonStyle(.bordered)
            .accessibilityIdentifier("shell.fixture.\(id)")
    }
}
#endif
