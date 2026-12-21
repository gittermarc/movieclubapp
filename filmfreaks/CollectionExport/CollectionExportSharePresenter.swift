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

    static var liveIfPermitted: Self? {
        guard DataSafetyRuntime.allowsLiveServices else { return nil }
        return guardedSystem { item, events, anchor in
            WindowActivitySheet(
                source: anchor.source, host: anchor.host, providers: { item.providers(requireLive: true) },
                mayPresent: events.mayPresent, complete: events.complete, didDismiss: events.didDismiss
            )
        }
    }

    static func guardedSystem(_ factory: @escaping Factory) -> Self {
        Self { item, events, anchor in
            guard DataSafetyRuntime.allowsLiveServices, events.mayPresent() else { return nil }
            return factory(item, events, anchor)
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
