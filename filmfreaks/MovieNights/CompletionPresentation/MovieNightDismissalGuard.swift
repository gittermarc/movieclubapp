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
        // SwiftUI can assign its own delegate later in this presentation update.
        // Reconcile once after it completes, never after dismantling the form.
        Task { @MainActor [weak controller] in controller?.install() }
    }
    static func dismantleUIViewController(_ controller: Controller, coordinator: ()) {
        controller.onAttempt = nil
        controller.restore()
    }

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
            if parent == nil { restore() }
            else { install() }
        }

        func install() {
            guard onAttempt != nil else { return }
            // Children can inherit a presenting controller. Only the actual
            // presented ancestor owns the sheet's interactive dismissal.
            var candidate = parent
            while let current = candidate {
                if current.presentingViewController?.presentedViewController === current,
                   let presentation = current.presentationController,
                   presentation.presentedViewController === current {
                    install(on: presentation)
                    return
                }
                candidate = current.parent
            }
            restore()
        }

        func install(on presentation: UIPresentationController) {
            guard presentation.delegate !== self else { return }
            restore()
            previous = presentation.delegate
            installed = presentation
            presentation.delegate = self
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
