import Foundation

/// Only available width and scaled control minima determine the arrangement.
nonisolated enum ContentContextLayoutPolicy {
    enum Arrangement: Equatable, Sendable { case inline, twoRows, vertical }

    static func arrangement(width: CGFloat, groupMinimum: CGFloat, memberMinimum: CGFloat,
                            activityWidth: CGFloat?, spacing: CGFloat,
                            usesAccessibilityText: Bool) -> Arrangement {
        guard width.isFinite, width > 0,
              groupMinimum.isFinite, groupMinimum > 0,
              memberMinimum.isFinite, memberMinimum > 0,
              spacing.isFinite, spacing >= 0 else { return .vertical }
        let activity = activityWidth ?? 0
        guard activity.isFinite, activity >= 0 else { return .vertical }
        let gaps: CGFloat = activityWidth == nil ? 1 : 2
        if !usesAccessibilityText, width >= groupMinimum + memberMinimum + activity + gaps * spacing {
            return .inline
        }
        if activityWidth == nil || width >= memberMinimum + activity + spacing {
            return .twoRows
        }
        return .vertical
    }
}
