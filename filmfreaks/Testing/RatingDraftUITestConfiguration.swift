#if DEBUG
import Foundation

/// A dedicated launch opt-in. Ordinary launches never construct these resources.
@MainActor
enum RatingDraftUITestConfiguration {
    static var isEnabled: Bool {
        DataSafetyRuntime.uiFixture?.kind == .ratingDraft
    }

    static var simulatesLocalFailure: Bool {
        ProcessInfo.processInfo.arguments.contains("-rating-ui-local-failure")
    }

    static var simulatesPendingSync: Bool {
        ProcessInfo.processInfo.arguments.contains("-rating-ui-pending-sync")
    }

    static var seedsCriteria: Bool { contains("-rating-ui-seeded-criteria") }
    static var seedsGroupReview: Bool { contains("-rating-ui-group-review") }
    static var startsWithoutProfile: Bool { contains("-rating-ui-no-profile") }
    static var usesAccessibilityText: Bool { contains("-rating-ui-large-text") }
    static var holdsDraftCheckpoint: Bool { contains("-rating-ui-hold-checkpoint") }
    static var holdsDraftCleanup: Bool { contains("-rating-ui-hold-cleanup") }
    static var usesPersonalList: Bool { contains("-rating-ui-personal-list") }
    static var usesCompactLists: Bool { contains("-rating-ui-compact-lists") }
    static var usesNarrowScreen: Bool { contains("-rating-ui-narrow-screen") }
    static var usesLongContextNames: Bool { contains("-rating-ui-long-context") }
    static var usesDetailHierarchy: Bool { contains("-rating-ui-detail-hierarchy") }
    static var detailCinemaPreset: DisplaySettings.AppearancePreset? {
        usesDetailHierarchy ? cinemaPreset(for: "-rating-ui-detail-theme") : nil
    }

    static var editorCinemaPreset: DisplaySettings.AppearancePreset? {
        usesDetailHierarchy ? nil : cinemaPreset(for: "-rating-ui-editor-theme")
    }

    private static func cinemaPreset(for option: String) -> DisplaySettings.AppearancePreset? {
        #if targetEnvironment(simulator)
        let arguments = ProcessInfo.processInfo.arguments
        guard isEnabled, DataSafetyRuntime.requiresIsolation,
              !DataSafetyRuntime.allowsLiveServices,
              let index = arguments.firstIndex(of: option),
              arguments.indices.contains(index + 1),
              let preset = DisplaySettings.AppearancePreset(rawValue: arguments[index + 1]),
              preset == .redCarpet || preset == .driveIn else { return nil }
        return preset
        #else
        return nil
        #endif
    }

    static var detailArtwork: Bool { detailCinemaPreset != nil && contains("-rating-ui-detail-artwork") }
    static var detailHighContrast: Bool { detailCinemaPreset != nil && contains("-rating-ui-detail-contrast") }
    static var editorHighContrast: Bool { editorCinemaPreset != nil && contains("-rating-ui-editor-contrast") }
    static var usesLongMovieTitle: Bool { contains("-rating-ui-long-title") }
    static var usesMissingMetadata: Bool { contains("-rating-ui-missing-metadata") }
    static var usesMetadataFailure: Bool { contains("-rating-ui-metadata-failure") }
    static var holdsMetadataLoad: Bool { contains("-rating-ui-hold-metadata") }
    static var usesUnknownWatchedDate: Bool { contains("-rating-ui-unknown-watched-date") }
    static var reducesMotion: Bool { contains("-rating-ui-reduce-motion") }
    static var reducesTransparency: Bool { contains("-rating-ui-reduce-transparency") }

    private static func contains(_ argument: String) -> Bool {
        ProcessInfo.processInfo.arguments.contains(argument)
    }

    static let sessionID: String = DataSafetyRuntime.uiFixture.flatMap {
        $0.kind == .ratingDraft ? $0.sessionID : nil
    } ?? DataSafetyRuntime.processID

    static var rootURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("RatingDraftUITests", isDirectory: true)
            .appendingPathComponent(sessionID, isDirectory: true)
    }

    static var defaults: UserDefaults {
        if isEnabled { return DataSafetyRuntime.defaults }
        guard let defaults = UserDefaults(suiteName: "filmfreaks.rating-draft-ui-test.\(sessionID)") else {
            preconditionFailure("Isolierte Entwurfstest-Einstellungen konnten nicht geöffnet werden.")
        }
        return defaults
    }
}
#endif
