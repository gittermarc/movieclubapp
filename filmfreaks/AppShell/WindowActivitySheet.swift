import CoreGraphics
import Foundation
internal import UIKit

nonisolated enum WindowActivityOutcome: Equatable, Sendable {
    case cancelled, finished, failed
}

/// One attempt and one already authorized representation. No route, file
/// encoding, domain model or authority to select an alternative host.
@MainActor
final class WindowActivitySheet: NSObject, UIPopoverPresentationControllerDelegate {
    private weak var source: UIView?
    private weak var host: UIViewController?
    private weak var activity: UIActivityViewController?
    private weak var owner: UIViewController?
    private weak var observation: WindowActivityAttachment?
    private let providers: @MainActor () -> [NSItemProvider]
    private let mayPresent: @MainActor () -> Bool
    private let complete: @MainActor (WindowActivityOutcome) -> Void
    private let didDismiss: @MainActor () -> Void
    private var attempted = false
    private var mounted = false
    private var closing = false
    private var watchingTransition = false
    private var dismissing = false

    init(source: UIView?, host: UIViewController?, providers: @escaping @MainActor () -> [NSItemProvider],
         mayPresent: @escaping @MainActor () -> Bool,
         complete: @escaping @MainActor (WindowActivityOutcome) -> Void,
         didDismiss: @escaping @MainActor () -> Void) {
        self.source = source
        self.host = host
        self.providers = providers
        self.mayPresent = mayPresent
        self.complete = complete
        self.didDismiss = didDismiss
    }

    var isAttached: Bool {
        guard mounted, let activity, let owner else { return false }
        return activity.presentingViewController === owner && owner.presentedViewController === activity
    }

    func present() -> Bool {
        guard !attempted, !closing, DataSafetyRuntime.allowsLiveServices else { return false }
        attempted = true
        guard let source, let host, mayPresent() else { return false }
        let items = providers()
        guard items.count == 1, items.first?.registeredTypeIdentifiers.count == 1,
              DataSafetyRuntime.allowsLiveServices else { return false }
        let configuration = UIActivityItemsConfiguration(itemProviders: items)
        let controller = UIActivityViewController(activityItemsConfiguration: configuration)
        let report = complete
        controller.completionWithItemsHandler = { [weak self] _, completed, _, error in
            let cancelled = (error as? CocoaError)?.code == .userCancelled || error is CancellationError
            let outcome: WindowActivityOutcome
            if cancelled { outcome = .cancelled }
            else if error != nil { outcome = .failed }
            else { outcome = completed ? .finished : .cancelled }
            // A late result still belongs to the original attempt even if
            // UIKit has released the sheet and the weak reference is gone.
            Task { @MainActor [weak self] in
                report(outcome)
                // UIKit owns the normal close, including any nested Files
                // picker. Only a withdrawal may actively dismiss the stack.
                self?.checkEnd()
            }
        }
        if source.traitCollection.userInterfaceIdiom == .pad {
            controller.modalPresentationStyle = .popover
            guard let popover = controller.popoverPresentationController else { return false }
            popover.sourceView = source
            // A null source rect follows the button's changing bounds.
            popover.sourceRect = .null
        }
        guard !closing, mayPresent(), DataSafetyRuntime.allowsLiveServices else { return false }
        activity = controller
        host.present(controller, animated: true) { [weak self] in
            self?.observePresentation()
            self?.checkEnd()
        }
        // UIKit may forward presentation to an ancestor. Bind to the actual
        // presenting pair for its entire life, including a refused close.
        guard let parent = controller.presentingViewController,
              parent.presentedViewController === controller else { return false }
        owner = parent
        mounted = true
        observePresentation()
        return true
    }

    private func observePresentation() {
        guard isAttached, let presentation = activity?.presentationController else { return }
        if presentation.delegate == nil { presentation.delegate = self }
        guard observation == nil, let container = presentation.containerView else { return }
        let observer = WindowActivityAttachment(frame: .zero)
        observer.isUserInteractionEnabled = false
        observer.onDetach = { [weak self] in self?.checkEnd() }
        container.addSubview(observer)
        observation = observer
    }

    func dismiss() {
        closing = true
        checkEnd()
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        guard presentationController.presentedViewController === activity else { return }
        finish()
    }

    /// Never finish on activity completion, scene inactivity or view loss
    /// alone. A cancelled interactive transition keeps the same owner.
    private func checkEnd() {
        guard mounted else { return }
        guard let activity else { finish(); return }
        if activity.isBeingPresented || activity.isBeingDismissed {
            guard !watchingTransition else { return }
            watchingTransition = true
            let accepted = activity.transitionCoordinator?.animate(alongsideTransition: nil) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.watchingTransition = false
                    self?.checkEnd()
                }
            }
            if accepted != true {
                // Registration can fail late in a transition. The delegate,
                // hierarchy observer and explicit completion remain armed.
                watchingTransition = false
            }
            return
        }
        guard let parent = activity.presentingViewController,
              parent.presentedViewController === activity else {
            if activity.viewIfLoaded?.window == nil { finish() }
            return
        }
        guard closing, !dismissing, owner === parent else { return }
        dismissing = true
        parent.dismiss(animated: true) { [weak self] in
            // Return from UIKit's hierarchy mutation before asking the
            // window coordinator to start the next navigation operation.
            Task { @MainActor [weak self] in self?.checkEnd() }
        }
    }

    private func finish() {
        guard mounted else { return }
        mounted = false
        didDismiss()
    }
}

/// An activity can disappear without its result handler being called.
/// Inspect the hierarchy only after UIKit has left its view update.
@MainActor
final class WindowActivityAttachment: UIView {
    var onDetach: (@MainActor @Sendable () -> Void)?
    private var attached = false

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            attached = true
        } else if attached {
            attached = false
            let callback = onDetach
            Task { @MainActor in callback?() }
        }
    }

    deinit {
        // The controller can be released without a delegate callback, or
        // before the view first entered a window. Only recheck ownership.
        let callback = onDetach
        Task { @MainActor in callback?() }
    }
}
