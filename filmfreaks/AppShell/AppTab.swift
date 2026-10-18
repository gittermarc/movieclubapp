import Foundation

/// Window-local selection. These identities do not depend on labels or ordering.
nonisolated enum AppTab: String, CaseIterable, Identifiable, Sendable {
    case club
    case movies
    case discover
    case stats
    case settings

    var id: String { rawValue }
}
