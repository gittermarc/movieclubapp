#if DEBUG && targetEnvironment(simulator)
import Foundation

/// Local attachment for the explicitly selected shell test. Exercise the same
/// registered data representation as the system adapter, without any system UI.
@MainActor
final class CollectionExportLocalReceiver: CollectionExportSharePresentation {
    private let item: CollectionExportShareItem
    private let events: CollectionExportShareEvents
    private weak var receiver: AppShellUITestExportReceiver?
    private var provider: NSItemProvider?
    private var progress: Progress?
    private var attempt: Int?
    var isAttached: Bool { provider != nil }

    init(item: CollectionExportShareItem, events: CollectionExportShareEvents,
         receiver: AppShellUITestExportReceiver) {
        self.item = item
        self.events = events
        self.receiver = receiver
    }

    func present() -> Bool {
        guard attempt == nil, let receiver, receiver.isAllowed, events.mayPresent() else { return false }
        let expected = receiver.scenario
        let providers = item.providers(requireLive: false)
        guard providers.count == 1, let provider = providers.first,
              provider.registeredTypeIdentifiers == [expected.typeIdentifier],
              provider.suggestedName == expected.filename, events.mayPresent() else { return false }
        self.provider = provider
        attempt = receiver.begin()
        // Allow the session to register the mount before the asynchronous reader asks for bytes.
        Task { @MainActor [weak self] in self?.request() }
        return true
    }

    private func request() {
        guard let provider, let receiver, receiver.isAllowed else {
            dismiss()
            return
        }
        let type = receiver.scenario.typeIdentifier
        progress = provider.loadDataRepresentation(forTypeIdentifier: type) { [weak self] bytes, error in
            let received = error == nil ? bytes : nil
            Task { @MainActor [weak self] in await self?.verify(received) }
        }
    }

    private func verify(_ bytes: Data?) async {
        guard isAttached, let attempt, let receiver, receiver.isAllowed else {
            dismiss()
            return
        }
        // The first attempt of the restriction journey reads the complete CSV.
        // Its second attempt must deliver a different file of the same type.
        let scenario = receiver.scenario
        let expected = scenario == .restrictCSV && attempt == 1 ? AppShellUITestExportScenario.clubSemicolon : scenario
        let reference = try? await expected.expectedFile()
        guard isAttached else { return }
        let matches: Bool
        if receiver.isAllowed, let bytes, let reference {
            matches = !bytes.isEmpty && bytes == reference.data && bytes == item.read()
        } else {
            matches = false
        }
        events.complete(receiver.finish(attempt: attempt, matches: matches))
        dismiss()
    }

    func dismiss() {
        guard isAttached else { return }
        provider = nil
        progress?.cancel()
        progress = nil
        events.didDismiss()
    }
}
#endif
