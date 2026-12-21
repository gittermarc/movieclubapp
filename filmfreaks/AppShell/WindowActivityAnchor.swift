import Foundation
internal import UIKit

/// Only UIKit identity and geometry are shared. The route type keeps the
/// feature-specific authorizations distinct even in the same scene.
@MainActor
final class WindowActivityAnchor<Route>: WindowActivitySourceAnchor {
    let originID: UUID?
    private weak var handoff: AppRatingHandoffCoordinator?
    private let visible: @MainActor (Bool) -> Bool
    private(set) weak var source: WindowActivitySource?
    private(set) weak var host: UIViewController?
    var onLoss: (@MainActor () -> Void)?
    private var lost = false

    init(handoff: AppRatingHandoffCoordinator, originID: UUID? = nil,
         visible: @escaping @MainActor (Bool) -> Bool) {
        self.handoff = handoff
        self.originID = originID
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

    static func bind(
        _ view: WindowActivitySource?, handoff: AppRatingHandoffCoordinator, originID: UUID? = nil,
        ownsRoute: @escaping @MainActor (AppRatingHandoffCoordinator) -> Bool
    ) -> WindowActivityAnchor<Route>? {
        // Never replace another pending or mounted attempt's loss callback.
        guard let view, view.anchor == nil, let window = view.window, let scene = window.windowScene,
              let host = view.owningController, ownsRoute(handoff) else { return nil }
        let anchor = WindowActivityAnchor<Route>(handoff: handoff, originID: originID) {
            [weak view, weak host, weak window, weak scene, weak handoff] mounted in
            guard let window, let scene, let view, let host, let handoff,
                  window.windowScene === scene, scene.activationState != .unattached,
                  view.window === window, host.viewIfLoaded?.window === window,
                  view.owningController === host, !window.isHidden, !host.isBeingDismissed,
                  ownsRoute(handoff) else { return false }
            // An activity extension may cover the button or deactivate the scene.
            if mounted { return true }
            guard window.isKeyWindow, scene.activationState == .foregroundActive,
                  view.isVisible(in: window) else { return false }
            var owner: UIViewController? = host
            while let current = owner {
                guard current.presentedViewController == nil, !current.isBeingPresented, !current.isBeingDismissed,
                      !current.isMovingToParent, !current.isMovingFromParent else { return false }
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
