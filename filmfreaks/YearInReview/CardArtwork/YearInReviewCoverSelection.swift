import Combine
import Foundation

/// Only the affirmative choice retains a grant. A withdrawal keeps the
/// choice visibly on until the person explicitly corrects it.
@MainActor
final class YearInReviewCoverSelection {
    private(set) var revision = UUID()
    private(set) var grant: YearInReviewCoverGrant?
    private(set) var lost = false
    private var subscription: AnyCancellable?

    func choose(_ grant: YearInReviewCoverGrant?, onLoss: @escaping @MainActor () -> Void) {
        clear()
        self.grant = grant
        subscription = grant?.observe(onLoss)
    }

    func clear() {
        revision = UUID()
        subscription = nil
        grant = nil
        lost = false
    }

    func retire(in preview: YearInReviewPreviewSession) {
        guard !lost, grant != nil else { return }
        subscription = nil
        lost = true
        revision = UUID()
        preview.reset()
        preview.state = .failed(.coverUnavailable)
    }
}

/// The view receives neither the poster address nor its identifying film.
@MainActor
struct YearInReviewCoverControl {
    let selected: Bool
    let available: Bool
    let set: (Bool) -> Void
}
