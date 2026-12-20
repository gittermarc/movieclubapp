import CoreGraphics
import Foundation
internal import SwiftUI
internal import UIKit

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

@MainActor
final class YearInReviewShareAnchor {
    private weak var handoff: AppRatingHandoffCoordinator?
    private let visible: @MainActor (Bool) -> Bool
    private(set) weak var source: UIView?
    private(set) weak var host: UIViewController?
    var onLoss: (@MainActor () -> Void)?
    private var lost = false

    init(handoff: AppRatingHandoffCoordinator, visible: @escaping @MainActor (Bool) -> Bool) {
        self.handoff = handoff
        self.visible = visible
    }

    func accepts(_ coordinator: AppRatingHandoffCoordinator, mounted: Bool) -> Bool {
        !lost && coordinator === handoff && visible(mounted)
    }

    func detach() {
        guard !lost else { return }
        lost = true
        onLoss?()
    }

    static func capture(_ view: YearInReviewShareSource?, route: YearInReviewShareRoute,
                        session: YearInReviewShareSession, handoff: AppRatingHandoffCoordinator) -> YearInReviewShareAnchor? {
        guard let view, let window = view.window, let host = view.owningController else { return nil }
        let anchor = YearInReviewShareAnchor(handoff: handoff) {
            [weak view, weak host, weak window, weak handoff, weak session] mounted in
            guard let window, let view, let host, let session, let handoff,
                  view.window === window, host.viewIfLoaded?.window === window,
                  view.owningController === host, !window.isHidden, !host.isBeingDismissed,
                  route.owns(session, in: handoff) else { return false }
            // Activity extensions may make this scene inactive or cover the button.
            // A transfer already in progress must still belong to this exact host.
            if mounted { return true }
            guard window.isKeyWindow, window.windowScene?.activationState == .foregroundActive,
                  view.isVisible(in: window), !host.isBeingPresented else { return false }
            var owner: UIViewController? = host
            while let current = owner {
                guard current.presentedViewController == nil, !current.isBeingDismissed,
                      !current.isMovingFromParent else { return false }
                owner = current.parent
            }
            return true
        }
        anchor.source = view
        anchor.host = host
        view.anchor = anchor
        return anchor
    }
}
