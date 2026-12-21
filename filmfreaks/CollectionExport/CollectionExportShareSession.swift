import Combine
import Foundation

/// One reservation per opening. The window coordinator keeps this owner
/// alive until the exact presentation has actually left the hierarchy.
@MainActor
final class CollectionExportShareSession: ObservableObject {
    let objectWillChange = ObservableObjectPublisher()
    private var active: CollectionExportShareAttempt?
    private var pending: CollectionExportShareTicket?
    private var starting = false
    private(set) var outcome: CollectionExportShareOutcome?
    var busy: Bool { active != nil }
    var closedWithoutResult: Bool { pending != nil }

    func start(opening: CollectionExportOpening, generation: UUID, anchor: CollectionExportShareAnchor?,
               handoff: AppRatingHandoffCoordinator, presenter: CollectionExportSharePresenter) {
        guard !busy, !starting, opening.share === self,
              let ticket = CollectionExportShareTicket(opening: opening, generation: generation),
              let preview = opening.preview else { return }
        starting = true
        defer { starting = false }
        pending = nil
        outcome = nil
        guard let anchor, anchor.originID == opening.id, anchor.accepts(handoff, mounted: false),
              handoff.activeSessionID == nil, !handoff.hasPendingRequest, !handoff.isTransitioning,
              !handoff.checkpointFailed, ticket.current, opening.confirm(generation: generation),
              ticket.current else {
            report(.failed, for: ticket)
            return
        }

        let id = ticket.id
        let item = CollectionExportShareItem(preview: preview, live: ticket.live) { [weak self] in
            self?.deliver(id)
        }
        let attempt = CollectionExportShareAttempt(ticket: ticket, item: item, anchor: anchor, handoff: handoff)
        active = attempt
        anchor.onLoss = { [weak self] in
            CollectionExportShareTrace.sourceLost.record()
            self?.revoke(id)
        }
        guard handoff.register(id: id, close: { [self] in
            revoke(id)
            return true
        }, dismiss: { [self] in revoke(id) }, isPresented: false) else {
            finish(attempt, refused: true)
            return
        }
        notify(opening)
        Task { @MainActor [weak self] in self?.present(id, presenter: presenter) }
    }

    /// Called only inside the provider's final main-actor turn. No await,
    /// encoding or cache between authorization and the data reply.
    private func deliver(_ id: UUID) -> Data? {
        guard let attempt = active, attempt.id == id, attempt.mounted else { return nil }
        guard attempt.permits(mounted: true),
              let file = attempt.ticket.opening?.file(generation: attempt.ticket.generation),
              active === attempt, !attempt.revoked else {
            revoke(id)
            return nil
        }
        return file.data
    }

    private func present(_ id: UUID, presenter: CollectionExportSharePresenter) {
        guard let attempt = active, attempt.id == id else { return }
        let events = CollectionExportShareEvents(
            mayPresent: { [weak attempt] in attempt?.permits(mounted: false) == true },
            complete: { [weak self] result in self?.complete(result, id: id) },
            didDismiss: { [weak self] in self?.removed(id) }
        )
        guard events.mayPresent(), let sheet = presenter.make(attempt.item, events, attempt.anchor),
              events.mayPresent() else {
            finish(attempt, refused: true)
            return
        }
        attempt.sheet = sheet
        let accepted = sheet.present()
        guard sheet.isAttached else {
            finish(attempt, refused: true)
            return
        }
        attempt.mounted = true
        attempt.handoff?.presentationDidMount(id: id)
        if !accepted || !attempt.permits(mounted: true) { revoke(id) }
    }

    /// Result and removal may arrive in either order. The first result closes
    /// the provider. Only a removal releases a mounted navigation reservation.
    private func complete(_ result: CollectionExportShareOutcome, id: UUID) {
        if let ticket = pending, ticket.id == id, active == nil {
            pending = nil
            report(result, for: ticket)
            return
        }
        guard let attempt = active, attempt.id == id, attempt.mounted,
              !attempt.revoked, attempt.result == nil else { return }
        attempt.result = result
        attempt.stopDelivery()
    }

    private func removed(_ id: UUID) {
        guard let attempt = active, attempt.id == id, attempt.mounted,
              attempt.sheet?.isAttached != true else { return }
        finish(attempt, refused: false)
    }

    func invalidate() {
        pending = nil
        outcome = nil
        if let attempt = active { revoke(attempt.id) }
    }

    /// Can be called from willSet or a view update. Deny reads immediately.
    /// Defer UIKit work, including any resulting navigation, to the next turn.
    private func revoke(_ id: UUID) {
        guard let attempt = active, attempt.id == id, !attempt.revoked else { return }
        attempt.revoked = true
        CollectionExportShareTrace.accessWithdrawn.record()
        attempt.stopDelivery()
        Task { @MainActor [weak self] in
            guard let self, let current = self.active, current.id == id else { return }
            if current.mounted {
                current.sheet?.dismiss()
            } else {
                self.finish(current, refused: false)
            }
        }
    }

    private func finish(_ attempt: CollectionExportShareAttempt, refused: Bool) {
        guard active === attempt else { return }
        CollectionExportShareTrace.removed.record()
        attempt.stopDelivery()
        attempt.anchor.onLoss = nil
        attempt.sheet = nil
        active = nil
        let ticket = attempt.ticket
        if attempt.revoked && attempt.result != .finished {
            notify(ticket.opening)
        } else if let result = attempt.result {
            report(result, for: ticket)
        } else if refused {
            report(.failed, for: ticket)
        } else {
            if ticket.current { pending = ticket }
            notify(ticket.opening)
        }
        if attempt.mounted {
            attempt.handoff?.didDismiss(id: attempt.id)
        } else {
            attempt.handoff?.cancelUnpresented(id: attempt.id)
        }
    }

    private func report(_ result: CollectionExportShareOutcome, for ticket: CollectionExportShareTicket) {
        switch result {
        case .finished: CollectionExportShareTrace.completed.record()
        case .cancelled: CollectionExportShareTrace.cancelled.record()
        case .failed: CollectionExportShareTrace.failed.record()
        }
        if ticket.current {
            ticket.end(consumed: result == .finished)
            outcome = result
        }
        notify(ticket.opening)
    }

    private func notify(_ opening: CollectionExportOpening?) {
        objectWillChange.send()
        opening?.objectWillChange.send()
    }
}
