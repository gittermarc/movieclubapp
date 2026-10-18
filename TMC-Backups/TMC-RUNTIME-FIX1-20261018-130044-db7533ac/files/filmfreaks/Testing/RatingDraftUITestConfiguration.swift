#if DEBUG
import Foundation

/// A dedicated launch opt-in. Normal Debug and all Release launches use the real app.
@MainActor
enum RatingDraftUITestConfiguration {
    static var isEnabled: Bool {
        ProcessInfo.processInfo.arguments.contains("-rating-draft-ui-test")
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
    static var usesLongMovieTitle: Bool { contains("-rating-ui-long-title") }
    static var usesMissingMetadata: Bool { contains("-rating-ui-missing-metadata") }
    static var usesMetadataFailure: Bool { contains("-rating-ui-metadata-failure") }
    static var holdsMetadataLoad: Bool { contains("-rating-ui-hold-metadata") }
    static var reducesMotion: Bool { contains("-rating-ui-reduce-motion") }
    static var reducesTransparency: Bool { contains("-rating-ui-reduce-transparency") }

    private static func contains(_ argument: String) -> Bool {
        ProcessInfo.processInfo.arguments.contains(argument)
    }

    static let sessionID: String = {
        let supplied = ProcessInfo.processInfo.environment["TMC_RATING_DRAFT_UI_SESSION_ID"] ?? ""
        return UUID(uuidString: supplied)?.uuidString.lowercased() ?? "missing-session"
    }()

    static var rootURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("RatingDraftUITests", isDirectory: true)
            .appendingPathComponent(sessionID, isDirectory: true)
    }

    static var defaults: UserDefaults {
        guard let defaults = UserDefaults(suiteName: "filmfreaks.rating-draft-ui-test.\(sessionID)") else {
            preconditionFailure("Isolierte Entwurfstest-Einstellungen konnten nicht geöffnet werden.")
        }
        return defaults
    }
}
#endif
