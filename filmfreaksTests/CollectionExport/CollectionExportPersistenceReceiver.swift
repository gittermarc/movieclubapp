#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// A local test host for a single provider read. Only the ordered
/// completion and dismissal are simulated. No live activity can be presented.
@MainActor
final class CollectionExportPersistenceReceiver: CollectionExportSharePresentation {
    private let handoff = AppRatingHandoffCoordinator()
    private let mounted = TestEventCounter()
    private let delivered = TestEventCounter()
    private var response: Data?
    private var item: CollectionExportShareItem?
    private var events: CollectionExportShareEvents?
    private(set) var isAttached = false

    func read(
        opening: CollectionExportOpening, navigation: AppShellState,
        before: CollectionExportPersistenceState, outcome: CollectionExportShareOutcome
    ) async throws -> Data {
        let route = CollectionExportShareRoute(navigation: navigation, handoff: handoff)
        let anchor = CollectionExportShareAnchor(handoff: handoff, originID: opening.id) { [weak self] _ in
            guard let self else { return false }
            return route.owns(opening, in: self.handoff)
        }
        let presenter = CollectionExportSharePresenter { [weak self] item, events, _ in
            guard let self, !DataSafetyRuntime.allowsLiveServices else { return nil }
            self.item = item
            self.events = events
            return self
        }
        defer { dismiss() }
        opening.share.start(opening: opening, generation: opening.generation, anchor: anchor,
                            handoff: handoff, presenter: presenter)
        before.verify("Übergabe reserviert")
        try await mounted.wait()
        let item = try #require(self.item)
        let file = try #require(opening.file(generation: opening.generation))
        let providers = item.providers(requireLive: false)
        try #require(providers.count == 1)
        let provider = try #require(providers.first)
        defer { withExtendedLifetime(provider) {} }
        before.verify("Empfänger montiert")
        _ = provider.loadDataRepresentation(forTypeIdentifier: item.typeIdentifier) { [weak self] data, error in
            let result = error == nil ? data : nil
            Task { @MainActor [weak self] in
                guard let self else { return }
                if self.delivered.value != 0 { Issue.record("Mehrfache Providerantwort") }
                self.response = result
                self.delivered.increment()
            }
        }
        before.verify("Bytes angefordert")
        try await delivered.wait()
        let actual = try #require(response)
        let identical = actual == file.data
        try #require(identical, "Gelieferte Bytes")
        before.verify("Bytes gelesen")
        events?.complete(outcome)
        before.verify("Abschluss vor Entfernung")
        dismiss()
        let released = handoff.activeSessionID == nil && !opening.share.busy
            && opening.share.outcome == outcome && !opening.isConfirmed
        try #require(released, "Freigabe der Übergabe")
        before.verify("Empfänger entfernt")
        return actual
    }

    func present() -> Bool {
        guard events?.mayPresent() == true else { return false }
        isAttached = true
        mounted.increment()
        return true
    }

    func dismiss() {
        guard isAttached else { return }
        isAttached = false
        events?.didDismiss()
        events = nil
        item = nil
    }
}
#endif
