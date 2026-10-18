import Foundation

/// Presentation geometry only. Both pairs use the actual proposed content width.
nonisolated enum ClubHomeLayoutPolicy {
    static let maximumReadableWidth: CGFloat = 1_040

    nonisolated struct Columns: Equatable, Sendable {
        let leading: CGFloat
        let trailing: CGFloat
    }

    static func columns(
        availableWidth: CGFloat, leadingMinimumWidth: CGFloat,
        trailingMinimumWidth: CGFloat, spacing: CGFloat, usesAccessibilityText: Bool
    ) -> Columns? {
        guard !usesAccessibilityText, availableWidth.isFinite, availableWidth > 0,
              leadingMinimumWidth.isFinite, leadingMinimumWidth > 0,
              trailingMinimumWidth.isFinite, trailingMinimumWidth > 0,
              spacing.isFinite, spacing >= 0 else { return nil }
        let minimum = leadingMinimumWidth + trailingMinimumWidth + spacing
        guard minimum.isFinite, availableWidth >= minimum else { return nil }
        // Give the poster/activity side a little more of the additional space,
        // while preserving the scaled minimum of the personal/year side.
        let leading = leadingMinimumWidth + (availableWidth - minimum) * 0.55
        return Columns(leading: leading, trailing: availableWidth - spacing - leading)
    }
}
