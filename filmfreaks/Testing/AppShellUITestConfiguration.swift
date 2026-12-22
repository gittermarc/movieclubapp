#if DEBUG
import Foundation

/// Explicit opt-in; ordinary Debug launches never construct these dependencies.
@MainActor
enum AppShellUITestConfiguration {
    static var isEnabled: Bool { DataSafetyRuntime.uiFixture?.kind == .appShell }
    static var holdsReadiness: Bool { contains("-shell-ui-hold-ready") }
    static var holdsStartupCompletion: Bool { isEnabled && contains("-shell-ui-hold-startup-completion") }
    static var startsWithQuickstart: Bool { contains("-shell-ui-quickstart") }
    static var restoresLaunchSelection: Bool { isEnabled && contains("-shell-ui-launch-selection") }
    static var omitsLaunchPreferences: Bool { restoresLaunchSelection && contains("-shell-ui-missing-preferences") }
    static var testsDisplayPersistence: Bool { isEnabled && contains("-shell-ui-display-persistence") }
    static var testsAccessibleDisplay: Bool {
        #if targetEnvironment(simulator)
        return testsDisplayPersistence && contains("-shell-ui-display-accessible")
            && DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices
        #else
        return false
        #endif
    }
    static var usesExport: Bool {
        #if targetEnvironment(simulator)
        guard contains("-shell-ui-export"), isEnabled, DataSafetyRuntime.requiresIsolation,
              !DataSafetyRuntime.allowsLiveServices else { return false }
        // Keep this session separate from all other feature scenarios.
        let allowed: Set<String> = ["-shell-ui-export", "-shell-ui-export-hold",
            "-shell-ui-export-no-profile", "-shell-ui-export-large-text", "-shell-ui-export-share",
            "-shell-ui-export-theme",
            "-shell-ui-start-narrow", "-shell-ui-scroll-viewport"]
        return ProcessInfo.processInfo.arguments.allSatisfy { option in
            if option.hasPrefix("-shell-ui-") { return allowed.contains(option) }
            return !option.hasPrefix("-tmc-") && !option.hasPrefix("-club-")
                && !option.hasPrefix("-planning-") && option != "-abschluss-acceptance"
        }
        #else
        return false
        #endif
    }

    static var holdsExport: Bool { usesExport && contains("-shell-ui-export-hold") }
    static var exportWithoutProfile: Bool { usesExport && contains("-shell-ui-export-no-profile") }
    static var exportLargeText: Bool { usesExport && contains("-shell-ui-export-large-text") }

    static var usesYearInReview: Bool {
        #if targetEnvironment(simulator)
        return isEnabled && DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices
            && contains("-shell-ui-year-in-review") && !contains("-tmc-performance")
            && !contains("-tmc-discovery-measure") && !contains("-tmc-year-review-measure")
        #else
        return false
        #endif
    }

    static var holdsYearInReviewPeople: Bool {
        usesYearInReview && contains("-shell-ui-year-in-review-hold-people")
    }

    static var usesRecommendations: Bool {
        isEnabled && DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices
            && contains("-shell-ui-recommendations") && !contains("-tmc-performance")
    }
    static var narrowRecommendations: Bool {
        usesRecommendations && contains("-shell-ui-recommendations-narrow")
    }
    static var personalRecommendations: Bool {
        usesRecommendations && contains("-shell-ui-recommendations-personal")
    }
    static var probesRecommendationFeedback: Bool {
        usesRecommendations && contains("-shell-ui-recommendations-feedback")
    }
    static var usesRecommendationJourney: Bool {
        #if targetEnvironment(simulator)
        return usesRecommendations && contains("-shell-ui-recommendations-journey")
        #else
        return false
        #endif
    }
    static var usesBacklogTaste: Bool {
        isEnabled && DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices
            && contains("-shell-ui-backlog-taste") && !contains("-tmc-performance")
    }
    static var usesNightRecommendations: Bool {
        isEnabled && DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices
            && usesClubHomeData && clubScenario == "night-recommendations" && !contains("-tmc-performance")
    }
    static var holdsRecommendationDetails: Bool {
        usesRecommendations && contains("-shell-ui-recommendations-hold")
    }
    static var suppliesStaleYear: Bool { testsDisplayPersistence && contains("-shell-ui-stale-year") }
    static var queuesEarlyPush: Bool { contains("-shell-ui-early-push") }
    static var usesReminderHandoff: Bool {
        AppShellUITestReminders.isEnabled && contains("-shell-ui-reminder-handoff")
    }
    static var holdsReminderCheckpoint: Bool { usesReminderHandoff && contains("-shell-ui-hold-checkpoint") }
    static var holdsReminderRead: Bool { usesReminderHandoff && queuesEarlyPush && holdsReadiness }
    static var usesClubHomeData: Bool { contains("-club-home-ui-test") }
    static var acceptancePhase: String? { isEnabled ? argument(after: "-abschluss-acceptance") : nil }
    static var usesAcceptanceData: Bool { acceptancePhase != nil }
    static var clubArtworkScenario: String? { argument(after: "-club-home-artwork") }
    static var clubAvatarScenario: String? { argument(after: "-club-home-avatars") }
    static var probesClubLayout: Bool { usesClubHomeData && contains("-club-home-layout-probes") }
    static var clubStartsWithLargeText: Bool { contains("-club-home-large-text") }
    static var clubDisplayStyle: String? { argument(after: "-club-home-display") }
    static var statsCinemaPreset: DisplaySettings.AppearancePreset? {
        #if targetEnvironment(simulator)
        guard isEnabled, DataSafetyRuntime.requiresIsolation, !DataSafetyRuntime.allowsLiveServices,
              AppShellUITestStatsProgress.isEnabled || usesYearInReview,
              !testsDisplayPersistence, !usesExport, !contains("-tmc-performance"),
              !contains("-tmc-discovery-measure"), !contains("-tmc-year-review-measure"),
              let name = argument(after: "-shell-ui-stats-theme"),
              let preset = DisplaySettings.AppearancePreset(rawValue: name),
              preset == .redCarpet || preset == .driveIn else { return nil }
        return preset
        #else
        return nil
        #endif
    }

    static var searchCinemaPreset: DisplaySettings.AppearancePreset? {
        #if targetEnvironment(simulator)
        guard isEnabled, DataSafetyRuntime.requiresIsolation, !DataSafetyRuntime.allowsLiveServices,
              !testsDisplayPersistence, !usesExport, !usesYearInReview, !usesClubHomeData,
              !contains("-tmc-performance"), !contains("-tmc-discovery-measure"),
              !contains("-tmc-year-review-measure"),
              AppShellUITestDiscoveryData.isEnabled || usesRecommendations,
              let name = argument(after: "-shell-ui-search-theme") else { return nil }
        switch name {
        case "redCarpet": return .redCarpet
        case "driveIn": return .driveIn
        default: return nil
        }
        #else
        return nil
        #endif
    }

    static var nightCinemaPreset: DisplaySettings.AppearancePreset? {
        #if targetEnvironment(simulator)
        guard isEnabled, DataSafetyRuntime.requiresIsolation, !DataSafetyRuntime.allowsLiveServices,
              !contains("-tmc-performance"), !testsDisplayPersistence, !probesClubLayout,
              let name = argument(after: "-shell-ui-night-theme"),
              AppShellUITestPlanningData.usesCalendarViewport || acceptancePhase == "film-selection"
                || (usesClubHomeData && (AppShellUITestCompletionControl.isEnabled || AppShellUITestReminders.isEnabled))
        else { return nil }
        switch name {
        case "redCarpet": return .redCarpet
        case "driveIn": return .driveIn
        default: return nil
        }
        #else
        return nil
        #endif
    }

    static var clubCinemaPreset: DisplaySettings.AppearancePreset? {
        #if targetEnvironment(simulator)
        guard isEnabled, probesClubLayout, DataSafetyRuntime.requiresIsolation,
              !DataSafetyRuntime.allowsLiveServices, !contains("-tmc-performance"),
              !testsDisplayPersistence, !usesAcceptanceData else { return nil }
        switch clubDisplayStyle {
        case "redCarpet": return .redCarpet
        case "driveIn": return .driveIn
        default: return nil
        }
        #else
        return nil
        #endif
    }
    static var clubReducesMotion: Bool { contains("-club-home-reduce-motion") }
    static var clubReducesTransparency: Bool { contains("-club-home-reduce-transparency") }
    static var clubIncreasesContrast: Bool { contains("-club-home-increase-contrast") }
    static var startsNarrow: Bool { contains("-shell-ui-start-narrow") }
    static var usesLongLayoutContext: Bool { contains("-shell-ui-long-layout-context") }
    static var holdsPushRefresh: Bool { contains("-shell-ui-hold-push-refresh") }
    static var holdsDraftCleanup: Bool { contains("-shell-ui-hold-draft-cleanup") }
    static var usesSettingsErrorData: Bool { contains("-shell-ui-settings-errors") }
    static var settingsCinemaPreset: DisplaySettings.AppearancePreset? {
        #if targetEnvironment(simulator)
        guard isEnabled, DataSafetyRuntime.requiresIsolation, !DataSafetyRuntime.allowsLiveServices,
              !testsDisplayPersistence, !usesYearInReview, !contains("-shell-ui-export"),
              !contains("-tmc-performance"), !contains("-tmc-discovery-measure"),
              !contains("-tmc-year-review-measure"),
              let name = argument(after: "-shell-ui-settings-theme") else { return nil }
        return DisplaySettings.AppearancePreset(rawValue: name)
        #else
        return nil
        #endif
    }

    static var deniesDisplayArchive: Bool {
        settingsCinemaPreset != nil && contains("-shell-ui-settings-locked")
    }
    static var groupDiscoveryScenario: String? { argument(after: "-shell-ui-group-discovery") }
    static var usesAccessibleGroups: Bool { isEnabled && groupDiscoveryScenario == "accessible-groups" }
    static var usesMonthActions: Bool { AppShellUITestStatsProgress.isEnabled && contains("-shell-ui-month-actions") }
    static var appRefreshScenario: String? { argument(after: "-shell-ui-app-refresh") }
    static var pushScenario: String { argument(after: "-shell-ui-push-scenario") ?? "activity" }
    static var pushGroup: String { argument(after: "-shell-ui-push-group") ?? "current" }
    static var clubScenario: String {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-club-home-scenario"),
              arguments.indices.contains(index + 1) else { return "full" }
        return arguments[index + 1]
    }

    private static func contains(_ value: String) -> Bool {
        ProcessInfo.processInfo.arguments.contains(value)
    }

    private static func argument(after value: String) -> String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: value), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }

    static let sessionID: String = DataSafetyRuntime.uiFixture.flatMap {
        $0.kind == .appShell ? $0.sessionID : nil
    } ?? DataSafetyRuntime.processID

    static var rootURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("AppShellUITests", isDirectory: true)
            .appendingPathComponent(sessionID, isDirectory: true)
    }

    static var defaults: UserDefaults {
        if isEnabled { return DataSafetyRuntime.defaults }
        guard let value = UserDefaults(suiteName: "filmfreaks.app-shell-ui-test.\(sessionID)") else {
            preconditionFailure("Isolierte Shell-Einstellungen konnten nicht geöffnet werden.")
        }
        return value
    }
}
#endif
