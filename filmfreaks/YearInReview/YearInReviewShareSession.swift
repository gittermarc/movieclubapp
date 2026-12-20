import Combine
import Foundation

/// One slot in one window's preview. The handoff registration retains this
/// owner until the sheet is actually gone, even if its route has closed.
@MainActor
final class YearInReviewShareSession: ObservableObject {
    @MainActor private final class Attempt {
        let id: UUID
        let ticket: YearInReviewShareTicket
        let anchor: YearInReviewShareAnchor
        let item: YearInReviewShareItem
        weak var handoff: AppRatingHandoffCoordinator?
        var sheet: (any YearInReviewSharePresentation)?
        var mounted = false
        var revoked = false
        var closing = false
        var outcome: YearInReviewShareOutcome?

        init(id: UUID, ticket: YearInReviewShareTicket, anchor: YearInReviewShareAnchor,
             item: YearInReviewShareItem, handoff: AppRatingHandoffCoordinator) {
            self.id = id
            self.ticket = ticket
            self.anchor = anchor
            self.item = item
            self.handoff = handoff
        }
    }

    private var active: Attempt?
    // A result may follow the actual dismissal. Keep only the attempt ID
    // until the next tap or invalidation, never its payload or anchor.
    private var awaitingResult: UUID?
    @Published private(set) var busy = false
    private(set) var failed = false
    #if DEBUG && targetEnvironment(simulator)
    private(set) var locallyChecked = false
    #endif

    func start(_ ticket: YearInReviewShareTicket, anchor: YearInReviewShareAnchor?,
               handoff: AppRatingHandoffCoordinator, presenter: YearInReviewSharePresenter) {
        guard active == nil, !busy, let result = ticket.current(in: self) else { return }
        awaitingResult = nil
        failed = false
        #if DEBUG && targetEnvironment(simulator)
        locallyChecked = false
        #endif
        guard let anchor, anchor.accepts(handoff, mounted: false),
              handoff.activeSessionID == nil, !handoff.isTransitioning, !handoff.hasPendingRequest,
              !handoff.checkpointFailed, ticket.current(in: self) === result else {
            objectWillChange.send()
            failed = true
            return
        }
        let id = UUID()
        let item = YearInReviewShareItem(png: result.png, year: ticket.year) { [weak self] in
            self?.admit(id, mounted: true) == true
        }
        let owner = Attempt(id: id, ticket: ticket, anchor: anchor, item: item, handoff: handoff)
        active = owner
        guard handoff.register(id: id, close: { [self] in
            revoke(id)
            return true
        }, dismiss: { [self] in revoke(id) }, isPresented: false) else {
            active = nil
            item.revoke()
            objectWillChange.send()
            failed = true
            return
        }
        busy = true
        anchor.onLoss = { [weak self] in self?.revoke(id) }
        Task { @MainActor [weak self] in self?.present(id, using: presenter) }
    }

    private func admit(_ id: UUID, mounted: Bool) -> Bool {
        guard let owner = active, owner.id == id, owner.mounted == mounted,
              !owner.revoked, owner.outcome == nil else { return false }
        guard let handoff = owner.handoff, handoff.activeSessionID == id,
              !handoff.hasPendingRequest, !handoff.isTransitioning, !handoff.checkpointFailed,
              !mounted || owner.sheet?.isAttached == true,
              owner.anchor.accepts(handoff, mounted: mounted),
              owner.ticket.current(in: self) != nil, !owner.revoked else {
            revoke(id)
            return false
        }
        return true
    }

    private func present(_ id: UUID, using presenter: YearInReviewSharePresenter) {
        guard let owner = active, owner.id == id, admit(id, mounted: false) else { return }
        let events = YearInReviewShareEvents(
            mayPresent: { [weak self] in self?.admit(id, mounted: false) == true },
            complete: { [weak self] in self?.receive($0, id: id) },
            didDismiss: { [weak self] in self?.ended(id) }
        )
        guard let sheet = presenter.make(owner.item, events, owner.anchor),
              events.mayPresent() else {
            finish(id, failure: true)
            return
        }
        owner.sheet = sheet
        guard sheet.present() else {
            finish(id, failure: true)
            return
        }
        owner.mounted = true
        owner.handoff?.presentationDidMount(id: id)
        _ = admit(id, mounted: true)
    }

    private func receive(_ outcome: YearInReviewShareOutcome, id: UUID) {
        if active == nil, awaitingResult == id {
            awaitingResult = nil
            if outcome == .failed {
                objectWillChange.send()
                failed = true
            }
            return
        }
        guard let owner = active, owner.id == id, owner.mounted, !owner.revoked,
              owner.outcome == nil else { return }
        owner.outcome = outcome
        owner.item.revoke()
        // The system can complete before the dismissal transition ends.
    }

    private func ended(_ id: UUID) {
        guard let owner = active, owner.id == id, owner.mounted else { return }
        finish(id, failure: owner.outcome == .failed)
    }

    /// May run in willSet or in the middle of a SwiftUI update. Close the
    /// permission now, perform UIKit and navigation work on the next turn.
    func invalidate() {
        awaitingResult = nil
        if let owner = active { revoke(owner.id) }
        if failed { failed = false }
        #if DEBUG && targetEnvironment(simulator)
        if locallyChecked { locallyChecked = false }
        #endif
    }

    private func revoke(_ id: UUID) {
        guard let owner = active, owner.id == id, !owner.revoked else { return }
        owner.revoked = true
        owner.item.revoke()
        Task { @MainActor [weak self] in
            guard let self, let current = self.active, current.id == id, !current.closing else { return }
            current.closing = true
            if current.mounted {
                current.sheet?.dismiss()
            } else {
                self.finish(id, failure: false)
            }
        }
    }

    private func finish(_ id: UUID, failure: Bool) {
        guard let owner = active, owner.id == id else { return }
        owner.item.revoke()
        owner.anchor.onLoss = nil
        let report = !owner.revoked && owner.ticket.current(in: self) != nil
        active = nil
        owner.sheet = nil
        awaitingResult = report && owner.mounted && owner.outcome == nil ? id : nil
        failed = report && failure
        #if DEBUG && targetEnvironment(simulator)
        locallyChecked = report && owner.outcome == .locallyChecked
        #endif
        busy = false
        if owner.mounted {
            owner.handoff?.didDismiss(id: id)
        } else {
            owner.handoff?.cancelUnpresented(id: id)
        }
    }
}
