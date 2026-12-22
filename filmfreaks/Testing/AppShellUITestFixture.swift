#if DEBUG
import Foundation
import Combine
import Dispatch

/// One owner for the same stores injected into the real shell.
@MainActor
final class AppShellUITestFixture: ObservableObject {
    let performance: PerformanceRun?
    let movieStore: MovieStore
    let userStore: UserStore
    let movieNightStore: MovieNightStore
    let goalsStore: GoalsStore
    let groupStore: CloudKitGroupStore
    let movieFeedback: MovieFeedbackLifecycle
    let discoveryReader: AppShellUITestGroupDiscoveryReader
    let displaySettings: DisplaySettings
    let draftStore: RatingDraftStore
    let searchViewModel: MovieSearchViewModel
    let searchThemeTrace: AppShellUITestSearchTrace?
    let recommendations: AppShellUITestRecommendations?
    let discoveryProgress: AppShellUITestDiscoveryProgress?
    let statsProgress: AppShellUITestStatsProgress?
    let yearInReview: AppShellUITestYearInReview?
    #if targetEnvironment(simulator)
    let yearPosters: AppShellUITestYearPosters?
    let nightThemeCalendarTrace: NightThemeCalendarTrace? =
        AppShellUITestConfiguration.nightCinemaPreset == nil ? nil : NightThemeCalendarTrace()
    let exportSession: AppShellUITestExport?
    #endif
    let statsViewModel: StatsViewModel?
    let statsPersonDetailsModel: StatsPersonDetailsModel?
    let clubHomeModel: ClubHomeModel
    let movieNightClock: AppShellUITestMovieNightClock?
    let completionControl = AppShellUITestCompletionControl()
    let reminderRead = AppShellUITestReminderReadGate()
    lazy var movieNightCompletion = makeCompletionCoordinator()
    lazy var personalReminders: AppShellUITestReminders? = AppShellUITestReminders.isEnabled
        ? AppShellUITestReminders(fixture: self) : nil
    let shellState = AppShellState()
    let pushInbox = AppPushInbox()
    lazy var refreshCoordinator = makeRefreshCoordinator()
    let refreshGate = AppShellUITestRefreshGate()
    let storeIdentity = UUID().uuidString
    let preparationError: String?
    let continuationResources: DataSafetyResources
    lazy var continuationCatalog = RatingDraftCatalogModel(store: draftStore)
    var capturedDraftAction: ClubHomeActionRequest?
    @Published var continuationPreparationError: String?
    private let draftAccess = RatingDraftUITestDraftFileAccess()
    @Published var isReady = !AppShellUITestConfiguration.holdsReadiness
    @Published private(set) var failsDraftWrites = false
    @Published private(set) var draftWriteHeld = false
    @Published var clubDataReady = !AppShellUITestConfiguration.usesClubHomeData
    @Published var coordinatedRefreshCount = 0
    @Published var completedDomainRefreshCount = 0
    @Published var activeMovieReadCount = 0
    @Published var peakMovieReadCount = 0
    @Published var flushPendingCount = 0
    @Published var retryRatingsCount = 0
    @Published var completedPullRefreshCount = 0
    @Published var refreshStatus = "not-started"
    @Published var fixtureNetworkAvailable = AppShellUITestConfiguration.appRefreshScenario != "offline"
    @Published var forcedWidth: CGFloat? = AppShellUITestConfiguration.startsNarrow ? 540 : nil
    @Published var clubUsesLargeText = AppShellUITestConfiguration.clubStartsWithLargeText
    @Published var detailInstances: Set<UUID> = []
    @Published var detailPeakCount = 0
    @Published var pushEnqueueCount = 0
    @Published var pushRefreshCount = 0
    var holdsPushRefresh = AppShellUITestConfiguration.holdsPushRefresh
    var pushRefreshWaiters: [CheckedContinuation<Void, Never>] = []
    var capturedClubAction: ClubHomeActionRequest?
    var clubReadBaseline: AppShellUITestClubReadEvidence?
    var planningRevisionFixturePrepared = false
    var acceptancePreparationStarted = false
    @Published var acceptanceState = "preparing"
    @Published var acceptanceError: String?
    @Published var clubReadState = "not-captured"

    @Published var planningUsesLargeText = ProcessInfo.processInfo.arguments.contains("-planning-large-text")
    @Published var planningReducesMotion = ProcessInfo.processInfo.arguments.contains("-planning-reduce-motion")
    @Published var planningReducesTransparency = ProcessInfo.processInfo.arguments.contains("-planning-reduce-transparency")
    @Published var planningIncreasesContrast = ProcessInfo.processInfo.arguments.contains("-planning-increase-contrast")

    init(performance: PerformanceRun? = nil) {
        self.performance = performance
        let review = performance == nil && AppShellUITestConfiguration.usesYearInReview
            ? AppShellUITestYearInReview() : nil
        yearInReview = review
        let timing: (any RatingSyncTiming)?
        let exportClub: ClubHomeModel?
        #if targetEnvironment(simulator)
        yearPosters = review == nil ? nil : AppShellUITestYearPosters()
        let session = performance == nil && AppShellUITestConfiguration.usesExport
            ? AppShellUITestExport() : nil
        exportSession = session
        if let session { timing = session } else { timing = review }
        exportClub = session?.makeClubModel()
        #else
        timing = review
        exportClub = nil
        #endif
        let nightClock = AppShellUITestMovieNightClock.makeIfRequested()
        movieNightClock = nightClock
        let defaults = AppShellUITestConfiguration.defaults
        let root = AppShellUITestConfiguration.rootURL
        let backlogTaste = performance == nil && (AppShellUITestConfiguration.usesBacklogTaste
            || AppShellUITestConfiguration.usesNightRecommendations)
        let scenario = performance == nil && AppShellUITestConfiguration.usesRecommendations
            ? AppShellUITestRecommendations(root: root,
                holdsFirst: AppShellUITestConfiguration.holdsRecommendationDetails) : nil
        recommendations = scenario
        if scenario != nil || backlogTaste {
            defaults.set("DE", forKey: WatchProvidersRegionSettings.storageKey)
        }
        let discoveryReader = performance == nil ? AppShellUITestGroupDiscoveryReader.makeIfRequested()
            : AppShellUITestGroupDiscoveryReader(scenario: "measurement")
        self.discoveryReader = discoveryReader ?? AppShellUITestGroupDiscoveryReader(scenario: "shell-default")
        if performance == nil && !defaults.bool(forKey: "AppShellUITest_PreparedDefaults") {
            defaults.set(!AppShellUITestConfiguration.startsWithQuickstart, forKey: "Onboarding_HasSeenQuickStart")
            if let discoveryReader {
                defaults.set(discoveryReader.initialGroupID, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
                if AppShellUITestConfiguration.usesAccessibleGroups {
                    defaults.set(discoveryReader.cachedContexts.first?.name, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupName)
                }
            } else if !AppShellUITestConfiguration.restoresLaunchSelection {
                defaults.set(Self.groupA, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
            }
            defaults.set(true, forKey: "AppShellUITest_PreparedDefaults")
        }
        if AppShellUITestConfiguration.usesReminderHandoff && AppShellUITestConfiguration.queuesEarlyPush
            && AppShellUITestConfiguration.startsWithQuickstart {
            // Exercise the outstanding onboarding sheet on this isolated relaunch only.
            defaults.set(false, forKey: "Onboarding_HasSeenQuickStart")
        }
        if AppShellUITestConfiguration.omitsLaunchPreferences {
            // Only the explicit shell session. Keep its file and seed markers.
            for key in [GroupScopedStorage.UserDefaultsKey.currentGroupId,
                        GroupScopedStorage.UserDefaultsKey.currentGroupName,
                        GroupScopedStorage.UserDefaultsKey.knownGroups,
                        GroupScopedStorage.UserDefaultsKey.selectedUserByGroup,
                        "Onboarding_HasSeenQuickStart"] {
                defaults.removeObject(forKey: key)
            }
            CurrentUserIdentityStore.setCurrentUser(id: nil, name: nil, defaults: defaults)
        }
        let testsDisplayPersistence = performance == nil && AppShellUITestConfiguration.testsDisplayPersistence
        // Every shell uses the verified session. Performance runs already
        // own the persistence instance whose creation they measured.
        let resources = performance?.resources
            ?? DataSafetyResources(appShellSessionID: AppShellUITestConfiguration.sessionID)
        continuationResources = resources
        let persistence = resources.persistence
        var errorMessage: String?
        if performance == nil {
            do {
                let groups = [Self.groupA, Self.groupB] + (discoveryReader?.cachedContexts.map(\.id) ?? [])
                try Self.prepareCollections(root: root, persistence: persistence, groups: groups)
                for groupID in groups {
                    if let context = discoveryReader?.cachedContexts.first(where: { $0.id == groupID }) {
                        GroupContextStore.upsert(context, defaults: defaults)
                    } else if discoveryReader == nil {
                        GroupContextStore.upsert(GroupContext(id: groupID,
                            name: groupID == Self.groupA ? "Shell-Gruppe A" : "Shell-Gruppe B",
                            scope: .private, zoneName: "group.\(groupID)", ownerName: "shell-fixture-owner"), defaults: defaults)
                    }
                }
            } catch { errorMessage = error.localizedDescription }
        }
        preparationError = errorMessage
        performance?.readings.storesStarted()
        let selection = performance != nil || AppShellUITestConfiguration.restoresLaunchSelection
            ? AppLaunchSelection(persistence: persistence, defaults: defaults) : nil
        let castService = performance?.cast.makeService()
        performance?.readings.movieStarted()
        let movieStore = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: persistence, defaults: defaults, ratingTiming: timing, networkIsAvailable: { false },
            automaticallyStartCloudSync: false,
            quickAddEnrichmentQueue: scenario?.quickAddQueue(),
            quickAddNow: {
                if let timing { return timing.now }
                if backlogTaste { return AppShellUITestClubData.now }
                return scenario == nil ? Date() : AppShellUITestRecommendationData.now
            },
            optionalMetadataService: castService,
            automaticallyEnrichMovieMetadata: !backlogTaste && timing == nil && AppShellUITestLibraryData.requested == nil
        ), launchSelection: selection)
        performance?.readings.movieFinished()
        self.movieStore = movieStore
        let nightPersistence = MovieNightLocalPersistence(baseDirectory: root)
        let reminderReader = AppShellUITestReminders.isEnabled
            ? AppShellUITestReminderReader(persistence: persistence, nights: nightPersistence) : nil
        userStore = UserStore(useCloud: false, persistence: persistence, defaults: defaults,
            memberReader: reminderReader, launchSelection: selection)
        if scenario != nil || backlogTaste || timing != nil {
            userStore.activate(context: movieStore.ratingWriteContext)
        }
        movieNightStore = MovieNightStore(useCloud: false, persistence: nightPersistence,
            defaults: defaults, cloudReader: reminderReader, beforeInitialLoad: reminderRead.beforeInitialLoad)
        goalsStore = GoalsStore.appShellUITest(defaults: defaults, movieStore: movieStore)
        goalsStore.activate(context: movieStore.ratingWriteContext)
        clubHomeModel = exportClub ?? review?.makeClubModel() ?? nightClock?.makeModel()
            ?? AppShellUITestClubData.makeModel(measuring: performance != nil)
        groupStore = CloudKitGroupStore(reader: self.discoveryReader, defaults: defaults)
        performance?.storesLoaded(movies: movieStore, users: userStore, home: clubHomeModel)
        movieFeedback = resources.makeMovieFeedback(movies: movieStore, users: userStore, groups: groupStore)
        if testsDisplayPersistence {
            let probe = DefaultsLaunchProbe.check(root: resources.rootURL, defaults: resources.defaults,
                domain: resources.suiteName, processID: DataSafetyRuntime.processID)
            if AppShellUITestConfiguration.suppliesStaleYear {
                defaults.set(true, forKey: DisplaySettings.Keys.showMovieYearInLists)
            }
            displaySettings = DisplaySettings(defaults: resources.defaults,
                archive: DisplaySettingsArchive(root: resources.rootURL), launchProbe: probe)
        } else if AppShellUITestConfiguration.deniesDisplayArchive {
            displaySettings = DisplaySettings(defaults: defaults,
                archive: DisplaySettingsArchive(root: resources.rootURL, allowsAccess: { false }))
        } else {
            displaySettings = DisplaySettings(defaults: defaults)
        }
        let observeRefresh = AppShellUITestConfiguration.appRefreshScenario == "online"
            && ProcessInfo.processInfo.arguments.contains("-shell-ui-refresh-editor-viewport")
        let observeCleanup = AppShellUITestConfiguration.holdsDraftCleanup
        if AppShellUITestConfiguration.isEnabled, observeRefresh || observeCleanup {
            // Exercise the same isolated root as the seeded collection. The
            // observer must confirm the bytes in the actual group hierarchy.
            let gate = refreshGate
            gate.draftCheckpoint = "pending"
            let access = AppShellUITestDraftCheckpoint(base: draftAccess, checkingRebase: observeCleanup) { status in
                DispatchQueue.main.async {
                    // Retain the first failed phase even if a later debounce succeeds.
                    if observeCleanup, gate.draftCheckpoint?.contains("/") == true { return }
                    gate.draftCheckpoint = status
                }
            }
            draftStore = RatingDraftStore(rootURL: root, fileAccess: access, debounce: 0.3)
        } else {
            draftStore = RatingDraftStore(rootURL: root, fileAccess: draftAccess,
                debounce: AppShellUITestConfiguration.usesReminderHandoff ? 60 : 0.3)
        }
        let progress = AppShellUITestDiscoveryProgress.isEnabled ? AppShellUITestDiscoveryProgress() : nil
        discoveryProgress = progress
        let trace = AppShellUITestConfiguration.searchCinemaPreset == nil ? nil : AppShellUITestSearchTrace()
        searchThemeTrace = trace
        searchViewModel = scenario?.makeModel(movies: movieStore.movies, backlog: movieStore.backlogMovies)
            ?? AppShellUITestSearch.makeModel(movies: movieStore.movies,
            backlog: movieStore.backlogMovies, discovery: progress?.client, trace: trace)
        let stats = AppShellUITestStatsProgress.isEnabled || AppShellUITestConfiguration.holdsYearInReviewPeople
            ? AppShellUITestStatsProgress() : nil
        statsProgress = stats
        let statsClient = stats?.client ?? StatsPopularityClient(snapshot: { [:] }, preload: { _ in .available })
        statsViewModel = performance?.makeStatsModel(context: movieStore.ratingWriteContext,
            count: movieStore.movies.count) ?? StatsViewModel(debounceNanos: 0, popularityClient: statsClient)
        statsPersonDetailsModel = AppShellUITestStatsProgress.makeDetailsModel()
        if AppShellUITestConfiguration.holdsDraftCleanup {
            draftAccess.holdCleanup { [weak self] in
                Task { @MainActor [weak self] in self?.draftWriteHeld = true }
            }
        }
        if AppShellUITestConfiguration.usesExport {
            fixtureNetworkAvailable = false
            clubDataReady = false
            isReady = false
        } else if review != nil {
            fixtureNetworkAvailable = false
            // Deliberately use a different mode on the dashboard than in the review.
            displaySettings.ratingDisplayMode = .ratingAverage
        } else if stats != nil {
            displaySettings.ratingDisplayMode = .fazitAverage
        }
        prepareSettingsErrorData()
        if let preset = AppShellUITestConfiguration.settingsCinemaPreset {
            displaySettings.applyPreset(preset)
        }
        if let preset = AppShellUITestConfiguration.statsCinemaPreset {
            displaySettings.applyPreset(preset)
        }
        if let preset = AppShellUITestConfiguration.searchCinemaPreset {
            displaySettings.applyPreset(preset)
        }
        if let preset = AppShellUITestConfiguration.nightCinemaPreset {
            displaySettings.applyPreset(preset)
        }
        if let library = AppShellUITestLibraryData.requested {
            displaySettings.ratingDisplayMode = .ratingAverage
            displaySettings.applyPreset(.redCarpet)
            if library == .accessible { forcedWidth = 320 }
        }
        if AppShellUITestConfiguration.narrowRecommendations { forcedWidth = 320 }
        if AppShellUITestConfiguration.usesLongLayoutContext {
            movieStore.currentGroupName = "Unsere Filmgruppe mit einem besonders langen Gruppennamen"
        }
        if AppShellUITestConfiguration.usesClubHomeData { isReady = false }
        if AppShellUITestConfiguration.usesAcceptanceData { isReady = false; clubDataReady = false }
        if AppShellUITestConfiguration.appRefreshScenario == "held-domain" { refreshGate.hold() }
        if AppShellUITestConfiguration.holdsReminderCheckpoint {
            draftAccess.holdCheckpoints { [weak self] in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if self.pushEnqueueCount == 1 {
                        self.deliverAcceptedReminder(duplicate: false)
                    }
                    self.draftWriteHeld = true
                }
            }
        }
        if AppShellUITestConfiguration.queuesEarlyPush {
            if AppShellUITestConfiguration.usesReminderHandoff { deliverAcceptedReminder(duplicate: false) }
            else { enqueuePush() }
        }
        if ClubRatingDraftUITestData.isEnabled {
            do { try ClubRatingDraftUITestData.seed(root: root, defaults: defaults, movies: movieStore.movies) }
            catch { continuationPreparationError = error.localizedDescription }
        }
    }

    func switchGroup() {
        movieStore.joinGroup(withInviteCode: movieStore.currentGroupId == Self.groupA ? Self.groupB : Self.groupA)
        synchronizeContext()
    }

    private static func prepareCollections(root: URL, persistence: PersistenceManager, groups: [String]) throws {
        #if targetEnvironment(simulator)
        if AppShellUITestConfiguration.usesExport {
            try AppShellUITestExportData.prepare(root: root, persistence: persistence, groups: groups)
            return
        }
        #endif
        try AppShellUITestCollectionSeed.prepare(root: root, persistence: persistence, groups: groups,
            movies: Self.movies, backlog: Self.fixtureBacklog, members: Self.members)
    }

    func synchronizeContext() {
        if performance == nil && !AppShellUITestConfiguration.usesAcceptanceData && !AppShellUITestConfiguration.restoresLaunchSelection
            && !AppShellUITestReminders.isEnabled && recommendations == nil && !AppShellUITestConfiguration.usesExport {
            userStore.currentGroupId = movieStore.currentGroupId
            userStore.users = Self.members
            userStore.selectedUser = Self.members[0]
        }
        goalsStore.activate(context: movieStore.ratingWriteContext)
        userStore.activate(context: movieStore.ratingWriteContext)
        movieNightStore.activate(context: movieStore.ratingWriteContext)
    }

    func switchProfile() {
        userStore.selectedUser = Self.members.first { $0.id != userStore.selectedUser?.id }
    }

    func openRating() {
        shellState.request(.rating(MovieRatingFlowRequest(movieId: Self.movieID,
            writeContext: movieStore.ratingWriteContext, entry: .ownRating)))
    }

    func toggleDraftFailure() {
        failsDraftWrites.toggle()
        draftAccess.setFailWrites(failsDraftWrites)
    }

    func releaseDraftOperations() {
        if AppShellUITestConfiguration.holdsDraftCleanup, refreshGate.draftCheckpoint?.contains("/") != true {
            refreshGate.draftCheckpoint = "released"
        }
        draftWriteHeld = false
        draftAccess.releaseOperations()
    }

    func restoreFixtureMovie() {
        guard !movieStore.movies.contains(where: { $0.id == Self.movieID }),
              let groupID = movieStore.currentGroupId,
              let movie = Self.movies(groupID: groupID).first(where: { $0.id == Self.movieID }) else { return }
        movieStore.movies.append(movie)
    }

    static let groupA = "shell-ui-group-a"
    static let groupB = "shell-ui-group-b"
    static let movieID = UUID(uuidString: "A29D3723-EF99-4F96-BD93-A221C603A400")!
    static let ratedMovieID = UUID(uuidString: "53678330-A695-4141-A8AA-AB52404F08CA")!
    static let backlogID = UUID(uuidString: "5AD68207-8C90-4690-BD61-14A741EC5DCB")!
    static var members: [User] {
        #if targetEnvironment(simulator)
        if AppShellUITestConfiguration.usesExport { return AppShellUITestExportData.members }
        #endif
        if AppShellUITestConfiguration.usesYearInReview { return AppShellUITestYearInReview.members }
        return [
            User(id: UUID(uuidString: "322334E4-7671-4443-B50B-D159BEE8EC05")!,
                 name: AppShellUITestConfiguration.usesLongLayoutContext
                    ? "Shell-Profil mit einem besonders langen Anzeigenamen" : "Shell-Profil Eins",
                 avatarVersion: avatarVersion),
            User(id: UUID(uuidString: "F9A2A089-FDBB-4324-8B25-C2A3747D078A")!, name: "Shell-Profil Zwei",
                 avatarVersion: avatarVersion)
        ]
    }

    private static var avatarVersion: String? {
        guard let scenario = AppShellUITestConfiguration.clubAvatarScenario, scenario != "missing" else { return nil }
        return "avatar-v1"
    }

    private static func fixtureBacklog(groupID: String) -> [Movie] {
        if let library = AppShellUITestLibraryData.requested { return library.backlog(groupID: groupID) }
        if AppShellUITestConfiguration.usesYearInReview { return [] }
        if AppShellUITestConfiguration.usesBacklogTaste || AppShellUITestConfiguration.usesNightRecommendations {
            return AppShellUITestBacklogTaste.backlog(groupID: groupID)
        }
        if AppShellUITestConfiguration.usesRecommendationJourney {
            // Only the alternative is seeded. The second option must arrive via Entdecken.
            return AppShellUITestAcceptanceData.backlog(groupID: groupID).filter {
                $0.id == AppShellUITestAcceptanceData.alternativeID
            }
        }
        if AppShellUITestConfiguration.usesRecommendations { return [] }
        if AppShellUITestConfiguration.usesAcceptanceData {
            return AppShellUITestAcceptanceData.backlog(groupID: groupID)
        }
        if AppShellUITestPlanningData.isEnabled { return AppShellUITestPlanningData.movies(groupID: groupID) }
        var movie = Movie(id: backlogID, title: "Lokaler Backlogfilm", year: "2025")
        movie.groupId = groupID
        return [movie]
    }

    private static func movies(groupID: String) -> [Movie] {
        if let library = AppShellUITestLibraryData.requested { return library.watched(groupID: groupID) }
        if AppShellUITestConfiguration.usesYearInReview {
            let history = AppShellUITestYearInReview.movies(groupID: groupID,
                holdPeople: AppShellUITestConfiguration.holdsYearInReviewPeople)
            #if targetEnvironment(simulator)
            return AppShellUITestYearPosters.addPaths(to: AppShellUITestYearClubData.movies(history))
            #else
            return history
            #endif
        }
        if AppShellUITestConfiguration.usesNightRecommendations {
            return nightRecommendationHistory(groupID: groupID)
        }
        if AppShellUITestConfiguration.usesBacklogTaste {
            return AppShellUITestBacklogTaste.watched(groupID: groupID)
        }
        if AppShellUITestConfiguration.usesRecommendations {
            return AppShellUITestRecommendationData.movies(groupID: groupID)
        }
        if AppShellUITestStatsProgress.isEnabled { return AppShellUITestStatsProgress.movies(groupID: groupID) }
        if AppShellUITestConfiguration.usesClubHomeData {
            return AppShellUITestClubData.movies(groupID: groupID)
        }
        var movie = Movie(id: movieID, title: "Lokaler Shell-Testfilm", year: "2026")
        movie.groupId = groupID
        if AppShellUITestConfiguration.usesAccessibleGroups {
            movie.posterPath = "/isolated-groups.png"
        }
        movie.watchedDate = Date(timeIntervalSince1970: 1_700_000_000)
        var rated = Movie(id: ratedMovieID, title: "Bereits bewerteter Shell-Film", year: "2025")
        rated.groupId = groupID
        rated.watchedDate = Date(timeIntervalSince1970: 1_690_000_000)
        rated.ratings = [Rating(reviewerId: members[0].id, reviewerName: members[0].name,
                                scores: [.suspense: 2], comment: "Lokale Testbewertung.", fazitScore: 7)]
        return [movie, rated]
    }
}
#endif
