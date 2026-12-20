import Foundation
internal import SwiftUI

/// The presenter must attach synchronously or decline. After attachment,
/// only didDismiss confirms that the actual presentation has gone away.
@MainActor
protocol YearInReviewSharePresentation: AnyObject {
    var isAttached: Bool { get }
    func present() -> Bool
    func dismiss()
}

@MainActor
struct YearInReviewSharePresenter {
    typealias Factory = @MainActor (
        YearInReviewShareItem, YearInReviewShareEvents, YearInReviewShareAnchor
    ) -> (any YearInReviewSharePresentation)?

    let make: Factory
}

nonisolated enum YearInReviewShareOutcome: Equatable, Sendable {
    case cancelled, finished, failed
    #if DEBUG && targetEnvironment(simulator)
    case locallyChecked
    #endif
}

@MainActor
struct YearInReviewShareEvents {
    let mayPresent: @MainActor () -> Bool
    let complete: @MainActor (YearInReviewShareOutcome) -> Void
    let didDismiss: @MainActor () -> Void
}

private nonisolated struct YearInReviewSharePresenterKey: EnvironmentKey {
    static let defaultValue: YearInReviewSharePresenter? = nil
}

extension EnvironmentValues {
    var yearInReviewSharePresenter: YearInReviewSharePresenter? {
        get { self[YearInReviewSharePresenterKey.self] }
        set { self[YearInReviewSharePresenterKey.self] = newValue }
    }
}
