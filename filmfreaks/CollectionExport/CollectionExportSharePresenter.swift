import Foundation
internal import SwiftUI
internal import UIKit

/// Return true only after a real attachment. Completion and removal
/// are independent events, and neither may complete a newer attempt.
@MainActor
protocol CollectionExportSharePresentation: AnyObject {
    var isAttached: Bool { get }
    func present() -> Bool
    func dismiss()
}

extension WindowActivitySheet: CollectionExportSharePresentation {}

typealias CollectionExportShareOutcome = WindowActivityOutcome

@MainActor
struct CollectionExportShareEvents {
    let mayPresent: @MainActor () -> Bool
    let complete: @MainActor (CollectionExportShareOutcome) -> Void
    let didDismiss: @MainActor () -> Void
}

@MainActor
struct CollectionExportSharePresenter {
    typealias Factory = @MainActor (
        CollectionExportShareItem, CollectionExportShareEvents, CollectionExportShareAnchor
    ) -> (any CollectionExportSharePresentation)?

    let make: Factory
    private var usesSystem = false
    #if DEBUG && targetEnvironment(simulator)
    var localSave: Factory?
    #endif

    init(_ make: @escaping Factory) {
        self.make = make
    }

    static var liveIfPermitted: Self? {
        guard DataSafetyRuntime.allowsLiveServices else { return nil }
        return guardedSystem { item, events, anchor in
            WindowActivitySheet(
                source: anchor.source, host: anchor.host, providers: { item.providers(requireLive: true) },
                mayPresent: events.mayPresent, complete: { events.complete(item.checkedResult($0)) },
                didDismiss: events.didDismiss
            )
        }
    }

    static func guardedSystem(_ factory: @escaping Factory) -> Self {
        var presenter = Self { item, events, anchor in
            guard DataSafetyRuntime.allowsLiveServices, events.mayPresent() else { return nil }
            return factory(item, events, anchor)
        }
        presenter.usesSystem = true
        return presenter
    }

    func forSaving(in panel: CollectionExportSavePanel) -> Self {
        // Injected local receivers stay local, including when a test
        // exercises the Files button. No live fallback in isolation.
        guard usesSystem else {
            #if DEBUG && targetEnvironment(simulator)
            if let localSave, DataSafetyRuntime.requiresIsolation { return Self(localSave) }
            #endif
            return self
        }
        return Self.guardedSystem { item, events, anchor in
            guard let host = anchor.host else { return nil }
            return CollectionExportSaveSheet(panel: panel, host: host, item: item, events: events)
        }
    }
}

private nonisolated struct CollectionExportSharePresenterKey: EnvironmentKey {
    static let defaultValue: CollectionExportSharePresenter? = nil
}

extension EnvironmentValues {
    var collectionExportSharePresenter: CollectionExportSharePresenter? {
        get { self[CollectionExportSharePresenterKey.self] }
        set { self[CollectionExportSharePresenterKey.self] = newValue }
    }
}
