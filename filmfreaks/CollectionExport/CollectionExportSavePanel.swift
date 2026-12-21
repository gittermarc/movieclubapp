import Combine
import CoreGraphics
import Foundation
internal import UIKit

/// One SwiftUI exporter slot per export screen. Binding changes and results
/// are distinct events. SwiftUI resets the binding before sending the result.
@MainActor
final class CollectionExportSavePanel: ObservableObject {
    @Published private(set) var sheet: CollectionExportSaveSheet?
    @Published private(set) var showing = false

    func attach(_ request: CollectionExportSaveSheet) -> Bool {
        guard sheet == nil, DataSafetyRuntime.allowsLiveServices else { return false }
        sheet = request
        showing = true
        CollectionExportShareTrace.savePresented.record()
        return true
    }

    func hide(_ request: CollectionExportSaveSheet) {
        guard sheet === request, showing else { return }
        showing = false
    }

    func remove(_ request: CollectionExportSaveSheet) {
        guard sheet === request else { return }
        hide(request)
        sheet = nil
    }
}

@MainActor
final class CollectionExportSaveSheet: CollectionExportSharePresentation {
    let item: CollectionExportShareItem
    private let events: CollectionExportShareEvents
    private weak var panel: CollectionExportSavePanel?
    private weak var host: UIViewController?
    private var started = false
    private var ending = false
    private var removed = false
    private var reported = false
    private var withdrawn = false

    init(panel: CollectionExportSavePanel, host: UIViewController, item: CollectionExportShareItem,
         events: CollectionExportShareEvents) {
        self.panel = panel
        self.host = host
        self.item = item
        self.events = events
    }

    var isAttached: Bool { panel?.sheet === self }

    func present() -> Bool {
        guard !started, !ending, let panel, host?.viewIfLoaded?.window != nil,
              DataSafetyRuntime.allowsLiveServices, events.mayPresent() else { return false }
        started = true
        return panel.attach(self)
    }

    func bindingClosed() {
        guard started, !ending else { return }
        ending = true
        CollectionExportShareTrace.saveBindingClosed.record()
        item.revoke()
        panel?.hide(self)
        // A system interruption or withdrawal need not produce a result.
        // Observe removal independently, after SwiftUI has reset the binding.
        Task { @MainActor [weak self] in self?.checkRemoval() }
    }

    func complete(_ outcome: CollectionExportShareOutcome) {
        // The session correlates a late result with the original ticket.
        guard started, !withdrawn, !reported else { return }
        reported = true
        events.complete(item.checkedResult(outcome))
        bindingClosed()
    }

    func dismiss() {
        withdrawn = true
        bindingClosed()
    }

    private weak var observation: WindowActivityAttachment?

    private func checkRemoval() {
        guard ending, !removed else { return }
        if let dialog = host?.presentedViewController,
           let container = dialog.presentationController?.containerView ?? dialog.viewIfLoaded,
           container.window != nil {
            if observation?.superview !== container {
                let observer = WindowActivityAttachment(frame: .zero)
                observer.isUserInteractionEnabled = false
                observer.onDetach = { [weak self] in self?.checkRemoval() }
                container.addSubview(observer)
                observation = observer
            }
            return
        }
        removed = true
        panel?.remove(self)
        events.didDismiss()
    }
}
