import Foundation

/// Per-consumer filter. Unknown during a profile change is different from
/// a confirmed empty file or an explicitly anonymous club view.
nonisolated struct MovieFeedbackVisibility: Equatable, Sendable {
    let context: MovieFeedbackContext?
    let isReady: Bool
    let hiddenIDs: Set<Int>
    let revision: UUID?

    var canHide: Bool { isReady && context != nil }

    static let anonymous = Self(context: nil, isReady: true, hiddenIDs: [], revision: nil)
    static let pending = Self(context: nil, isReady: false, hiddenIDs: [], revision: nil)
}
