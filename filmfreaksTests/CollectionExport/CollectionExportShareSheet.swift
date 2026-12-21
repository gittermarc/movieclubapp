#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// The host can complete, disappear or send an obsolete callback independently.
@MainActor
final class CollectionExportShareSheet: CollectionExportSharePresentation {
    let item: CollectionExportShareItem
    let events: CollectionExportShareEvents
    private weak var rig: CollectionExportShareRig?
    private(set) var dismissals = 0
    var isAttached = false

    init(_ item: CollectionExportShareItem, _ events: CollectionExportShareEvents, rig: CollectionExportShareRig) {
        self.item = item
        self.events = events
        self.rig = rig
    }

    func present() -> Bool {
        guard let rig, rig.attach, events.mayPresent() else { return false }
        isAttached = true
        rig.install(self)
        return true
    }

    func dismiss() { dismissals += 1 }

    func remove() {
        isAttached = false
        events.didDismiss()
    }

    func provider(requireLive: Bool = false) throws -> NSItemProvider {
        let providers = item.providers(requireLive: requireLive)
        try #require(providers.count == 1)
        return try #require(providers.first)
    }
}

/// Initiate the real load without yielding. The test can withdraw access in
/// this very actor turn before the provider's delivery reaches the MainActor.
@MainActor
final class CollectionExportShareRead {
    private let replies = TestEventCounter()
    private var bytes: Data?
    private var errorReturned = false

    init(_ provider: NSItemProvider, type: String) {
        let replies = self.replies
        _ = provider.loadDataRepresentation(forTypeIdentifier: type) { @Sendable [self] data, error in
            let failed = error != nil
            Task { @MainActor in
                if replies.value > 0 { Issue.record("Mehrere Antworten auf denselben Abruf.") }
                self.bytes = data
                self.errorReturned = failed
                replies.increment()
            }
        }
    }

    func expect(_ expected: Data?) async throws {
        try await replies.wait()
        let exact = bytes == expected
        #expect(exact)
        #expect(errorReturned == (expected == nil))
        #expect(replies.value == 1)
    }
}
#endif
