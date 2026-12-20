import CoreGraphics
import Foundation
internal import UIKit

extension YearInReviewSharePresenter {
    static var liveIfPermitted: Self? {
        guard DataSafetyRuntime.allowsLiveServices else { return nil }
        return guardedSystem { item, events, anchor in
            YearInReviewSystemShare(item: item, events: events, anchor: anchor)
        }
    }

    /// Keep a captured factory harmless if isolation becomes stricter.
    static func guardedSystem(_ factory: @escaping Factory) -> Self {
        Self { item, events, anchor in
            guard DataSafetyRuntime.allowsLiveServices, events.mayPresent() else { return nil }
            return factory(item, events, anchor)
        }
    }
}

@MainActor
private final class YearInReviewSystemShare: NSObject, YearInReviewSharePresentation,
                                         UIPopoverPresentationControllerDelegate {
    private let item: YearInReviewShareItem
    private let events: YearInReviewShareEvents
    private let anchor: YearInReviewShareAnchor
    private weak var activity: UIActivityViewController?
    private var closing = false
    private var ended = false

    var isAttached: Bool {
        guard !ended, !closing, let activity, let parent = activity.presentingViewController else { return false }
        return parent.presentedViewController === activity
    }

    init(item: YearInReviewShareItem, events: YearInReviewShareEvents, anchor: YearInReviewShareAnchor) {
        self.item = item
        self.events = events
        self.anchor = anchor
    }

    func present() -> Bool {
        guard let source = anchor.source, let host = anchor.host, events.mayPresent(),
              DataSafetyRuntime.allowsLiveServices else { return false }
        let configuration = UIActivityItemsConfiguration(itemProviders: item.providers(requireLive: true))
        let controller = UIActivityViewController(activityItemsConfiguration: configuration)
        let report = events.complete
        controller.completionWithItemsHandler = { [weak self] _, completed, _, error in
            let cancelled = (error as? CocoaError)?.code == .userCancelled || error is CancellationError
            let outcome: YearInReviewShareOutcome
            if cancelled { outcome = .cancelled }
            else if error != nil { outcome = .failed }
            else { outcome = completed ? .finished : .cancelled }
            Task { @MainActor [weak self] in
                report(outcome)
                self?.dismiss()
            }
        }
        if source.traitCollection.userInterfaceIdiom == .pad {
            controller.modalPresentationStyle = .popover
            guard let popover = controller.popoverPresentationController else { return false }
            popover.sourceView = source
            // UIKit tracks the real button as the window rotates or resizes.
            popover.sourceRect = .null
            popover.delegate = self
        } else {
            controller.modalPresentationStyle = .pageSheet
        }
        controller.presentationController?.delegate = self
        let observation = YearInReviewShareAttachment(frame: .zero)
        observation.isUserInteractionEnabled = false
        observation.onDetach = { [weak self] in self?.checkEnd() }
        controller.view.addSubview(observation)
        guard events.mayPresent(), DataSafetyRuntime.allowsLiveServices else { return false }
        activity = controller
        host.present(controller, animated: true) { [weak self] in self?.checkEnd() }
        // UIKit installs this relationship synchronously, before animation.
        // A refused presentation never becomes a mounted handoff.
        guard isAttached else { return false }
        controller.presentationController?.delegate = self
        return true
    }

    func dismiss() {
        closing = true
        checkEnd()
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        guard presentationController.presentedViewController === activity else { return }
        finish()
    }

    /// A remote activity can temporarily hide the sheet. Loss of a view alone
    /// does not end ownership. A cancelled interactive transition keeps it.
    private func checkEnd() {
        guard !ended else { return }
        guard let activity else { finish(); return }
        if activity.isBeingPresented || activity.isBeingDismissed {
            let observed = activity.transitionCoordinator?.animate(alongsideTransition: nil) { [weak self] _ in
                Task { @MainActor [weak self] in self?.checkEnd() }
            }
            if observed != true {
                // UIKit can already be finishing when registration is attempted.
                // Recheck the hierarchy, never infer dismissal from elapsed time.
                Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .milliseconds(50))
                    self?.checkEnd()
                }
            }
            return
        }
        guard let parent = activity.presentingViewController else {
            if activity.viewIfLoaded?.window == nil { finish() }
            return
        }
        guard closing, parent.presentedViewController === activity else { return }
        parent.dismiss(animated: true) { [weak self] in self?.checkEnd() }
    }

    private func finish() {
        guard !ended else { return }
        ended = true
        events.didDismiss()
    }
}

/// Covers a system dismissal that omits the activity callback. Do not retain
/// the sheet here or call into the coordinator during UIKit's hierarchy update.
@MainActor
private final class YearInReviewShareAttachment: UIView {
    var onDetach: (@MainActor () -> Void)?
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
}
