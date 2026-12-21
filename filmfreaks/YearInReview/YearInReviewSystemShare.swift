import Foundation
internal import UIKit

extension WindowActivitySheet: YearInReviewSharePresentation {}

extension YearInReviewSharePresenter {
    static var liveIfPermitted: Self? {
        guard DataSafetyRuntime.allowsLiveServices else { return nil }
        return guardedSystem { item, events, anchor in
            WindowActivitySheet(
                source: anchor.source, host: anchor.host, providers: { item.providers(requireLive: true) },
                mayPresent: events.mayPresent, complete: { result in
                    switch result {
                    case .cancelled: events.complete(.cancelled)
                    case .finished: events.complete(.finished)
                    case .failed: events.complete(.failed)
                    }
                }, didDismiss: events.didDismiss
            )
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
