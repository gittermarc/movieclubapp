internal import SwiftUI
import UIKit

/// Real UIKit containment gives the fixture stable child controllers and
/// completed appearance callbacks independently of SwiftUI's render scheduling.
@MainActor
final class MovieWatchedDateNativeTabHost {
    private let tabs = UITabBarController()
    private let detail: WatchedDateAppearanceController
    private let other: WatchedDateAppearanceController
    private let window: UIWindow
    private weak var previousKeyWindow: UIWindow?

    init(
        detailView: AnyView, detailDidAppear: @escaping @MainActor () -> Void,
        detailDidDisappear: @escaping @MainActor () -> Void, otherDidAppear: @escaping @MainActor () -> Void
    ) {
        detail = WatchedDateAppearanceController(rootView: detailView)
        other = WatchedDateAppearanceController(rootView: AnyView(Text("Anderer Tab")))
        detail.didAppear = detailDidAppear
        detail.didDisappear = detailDidDisappear
        other.didAppear = otherDidAppear
        detail.tabBarItem = UITabBarItem(title: "Film", image: UIImage(systemName: "film"), tag: 0)
        other.tabBarItem = UITabBarItem(title: "Andere", image: UIImage(systemName: "square"), tag: 1)
        tabs.setViewControllers([detail, other], animated: false)

        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        if let scene {
            window = UIWindow(windowScene: scene)
            window.frame = scene.coordinateSpace.bounds
            previousKeyWindow = scene.windows.first { $0.isKeyWindow }
        } else {
            window = UIWindow(frame: CGRect(x: 0, y: 0, width: 1_024, height: 1_024))
        }
        window.rootViewController = tabs
    }

    var selectedTab: Int { tabs.selectedIndex }
    var detailControllerID: ObjectIdentifier { ObjectIdentifier(detail) }
    var isDetailVisible: Bool {
        !window.isHidden && tabs.selectedViewController === detail && detail.viewIfLoaded?.window === window
    }

    func show() {
        window.makeKeyAndVisible()
        tabs.view.layoutIfNeeded()
    }

    func selectTab(_ index: Int) {
        precondition(index == 0 || index == 1)
        tabs.selectedIndex = index
        tabs.view.layoutIfNeeded()
    }

    func close() {
        let restoreKeyWindow = window.isKeyWindow
        window.isHidden = true
        window.rootViewController = nil
        if restoreKeyWindow, let previousKeyWindow, !previousKeyWindow.isHidden {
            previousKeyWindow.makeKey()
        }
    }
}

@MainActor
private final class WatchedDateAppearanceController: UIHostingController<AnyView> {
    var didAppear: (@MainActor () -> Void)?
    var didDisappear: (@MainActor () -> Void)?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        didAppear?()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        didDisappear?()
    }
}
