import Foundation
internal import SwiftUI

/// A route, not a second navigator. All references are local to the
/// destination's shell. The identity of the handoff also identifies the window.
@MainActor
struct YearInReviewShareRoute {
    weak var navigation: AppShellState?
    weak var opening: YearInReviewOpening?
    weak var handoff: AppRatingHandoffCoordinator?

    func owns(_ session: YearInReviewShareSession, in coordinator: AppRatingHandoffCoordinator) -> Bool {
        guard let navigation, let opening, handoff === coordinator,
              navigation.selectedTab == .stats, navigation.context == opening.context,
              navigation.yearInReviewOpening === opening, navigation.presentation == nil,
              navigation.pendingIntent == nil, navigation.feedbackMessage == nil else { return false }
        return opening.model?.cardSession.preview.share === session
    }
}

private nonisolated struct YearInReviewShareRouteKey: EnvironmentKey {
    static let defaultValue: YearInReviewShareRoute? = nil
}

extension EnvironmentValues {
    var yearInReviewShareRoute: YearInReviewShareRoute? {
        get { self[YearInReviewShareRouteKey.self] }
        set { self[YearInReviewShareRouteKey.self] = newValue }
    }
}

typealias YearInReviewShareAnchor = WindowActivityAnchor<YearInReviewShareRoute>

extension WindowActivityAnchor where Route == YearInReviewShareRoute {
    static func capture(_ view: YearInReviewShareSource?, route: YearInReviewShareRoute,
                        session: YearInReviewShareSession, handoff: AppRatingHandoffCoordinator) -> YearInReviewShareAnchor? {
        bind(view, handoff: handoff) { [weak session] coordinator in
            guard let session else { return false }
            return route.owns(session, in: coordinator)
        }
    }
}
