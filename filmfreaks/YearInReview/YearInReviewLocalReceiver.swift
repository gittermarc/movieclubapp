#if DEBUG && targetEnvironment(simulator)
import Foundation
import UniformTypeIdentifiers

extension YearInReviewSharePresenter {
    static var localReceiver: Self {
        Self { item, events, _ in
            guard DataSafetyRuntime.requiresIsolation, !DataSafetyRuntime.allowsLiveServices else { return nil }
            return YearInReviewLocalReceiver(item: item, events: events)
        }
    }
}

/// Only the isolated simulator fixture uses this receiver. Exercise the
/// actual provider asynchronously without constructing any system UI.
@MainActor
private final class YearInReviewLocalReceiver: YearInReviewSharePresentation {
    private let item: YearInReviewShareItem
    private let events: YearInReviewShareEvents
    private var provider: NSItemProvider?
    private var progress: Progress?
    var isAttached: Bool { provider != nil }

    init(item: YearInReviewShareItem, events: YearInReviewShareEvents) {
        self.item = item
        self.events = events
    }

    func present() -> Bool {
        let providers = item.providers(requireLive: false)
        let type = UTType.png.identifier
        guard providers.count == 1, let provider = providers.first,
              provider.registeredTypeIdentifiers == [type], provider.suggestedName == item.filename,
              events.mayPresent(), !DataSafetyRuntime.allowsLiveServices else { return false }
        self.provider = provider
        progress = provider.loadDataRepresentation(forTypeIdentifier: type) { [weak self] bytes, _ in
            Task { @MainActor [weak self] in
                guard let self, self.provider != nil else { return }
                if let bytes, bytes == self.item.read() {
                    self.events.complete(.locallyChecked)
                } else {
                    self.events.complete(.failed)
                }
                self.dismiss()
            }
        }
        return true
    }

    func dismiss() {
        guard provider != nil else { return }
        provider = nil
        progress?.cancel()
        progress = nil
        events.didDismiss()
    }
}
#endif
