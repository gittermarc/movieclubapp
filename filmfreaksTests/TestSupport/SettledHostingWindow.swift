import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

/// Image and geometry callbacks can precede UIKit's first viewDidAppear.
/// Keep one non-key window and controller alive for the entire measurement.
@MainActor
final class SettledHostingWindow {
    let window: UIWindow
    private let controller: SettledHostingController
    var view: UIView { controller.view }
    var appearances: Int { controller.appearances }
    var departures: Int { controller.departures }

    init<Content: View>(rootView: Content, viewport: CGSize? = nil) throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let preferred = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        let scene = try #require(preferred)
        window = SettledTestWindow(windowScene: scene)
        controller = SettledHostingController(rootView: AnyView(rootView))
        if let viewport {
            window.frame = CGRect(origin: .zero, size: viewport)
        }
    }

    func show() async throws {
        window.rootViewController = controller
        window.isHidden = false
        view.layoutIfNeeded()
        try await dataSafetyEventually("TMC_DETAIL:appearance Die gehostete Ansicht muss vollständig erschienen sein.") {
            self.appearances > 0 && self.controller.viewIfLoaded?.window === self.window
        }
        try #require(window.rootViewController === controller && !window.isHidden && !window.isKeyWindow)
        try #require(appearances == 1 && departures == 0)
    }

    func close() {
        window.isHidden = true
        window.rootViewController = nil
    }
}

@MainActor
private final class SettledTestWindow: UIWindow {
    override var canBecomeKey: Bool { false }
}

@MainActor
private final class SettledHostingController: UIHostingController<AnyView> {
    private(set) var appearances = 0
    private(set) var departures = 0

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        appearances += 1
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        departures += 1
    }
}
