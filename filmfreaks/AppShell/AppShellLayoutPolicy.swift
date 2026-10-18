import Foundation

/// Uses the space the window actually offers and the user's scaled text metrics.
/// The same policy applies to a narrow iPad window and a narrow phone window.
nonisolated enum AppShellLayoutPolicy {
    static let movieColumnSpacing: CGFloat = 24

    static func supportsMovieColumns(
        availableWidth: CGFloat,
        collectionMinimumWidth: CGFloat,
        detailMinimumWidth: CGFloat,
        usesAccessibilityText: Bool
    ) -> Bool {
        guard availableWidth.isFinite, collectionMinimumWidth.isFinite,
              detailMinimumWidth.isFinite, availableWidth > 0,
              collectionMinimumWidth > 0, detailMinimumWidth > 0,
              !usesAccessibilityText else { return false }
        return availableWidth >= collectionMinimumWidth + detailMinimumWidth + movieColumnSpacing
    }
}
