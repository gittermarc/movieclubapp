internal import SwiftUI
internal import UIKit

/// Reports a blocked interactive dismissal in the existing sheet. Restores its
/// previous delegate when the inline form leaves; no additional presentation.
struct MovieNightDismissalGuard: UIViewControllerRepresentable {
    let blocked: Bool
    let onAttempt: () -> Void

    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.blocked = blocked
        controller.onAttempt = onAttempt
        controller.install()
    }
    static func dismantleUIViewController(_ controller: Controller, coordinator: ()) { controller.restore() }

    final class Controller: UIViewController, UIAdaptivePresentationControllerDelegate {
        var blocked = false
        var onAttempt: (() -> Void)?
        private weak var installed: UIPresentationController?
        private weak var previous: (any UIAdaptivePresentationControllerDelegate)?

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            install()
        }

        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            install()
        }

        func install() {
            var candidate: UIViewController? = self
            while let current = candidate {
                if current.presentingViewController != nil, let presentation = current.presentationController {
                    if presentation.delegate !== self {
                        restore()
                        previous = presentation.delegate
                        installed = presentation
                        presentation.delegate = self
                    }
                    return
                }
                candidate = current.parent
            }
        }

        func restore() {
            if let installed, installed.delegate === self { installed.delegate = previous }
            installed = nil
            previous = nil
        }

        func presentationControllerShouldDismiss(_ presentationController: UIPresentationController) -> Bool {
            !blocked && (previous?.presentationControllerShouldDismiss?(presentationController) ?? true)
        }

        func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
            if blocked { onAttempt?() }
            else { previous?.presentationControllerDidAttemptToDismiss?(presentationController) }
        }

        func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
            previous?.presentationControllerDidDismiss?(presentationController)
        }

        func presentationControllerWillDismiss(_ presentationController: UIPresentationController) {
            previous?.presentationControllerWillDismiss?(presentationController)
        }
    }
}
