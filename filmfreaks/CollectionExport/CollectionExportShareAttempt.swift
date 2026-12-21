import Foundation

/// Safe to retain while waiting for a late completion. Neither the file,
/// the choices, the originating window nor the coordinator are retained.
@MainActor
struct CollectionExportShareTicket {
    let id = UUID()
    weak var opening: CollectionExportOpening?
    let generation: UUID
    let version: ObjectIdentifier
    let live: Bool

    init?(opening: CollectionExportOpening, generation: UUID) {
        guard let version = opening.shareVersion(generation: generation) else { return nil }
        let runtime = DataSafetyRuntime.currentSnapshot
        #if DEBUG && targetEnvironment(simulator)
        guard runtime.allowsLiveServices || runtime.effectiveDecision.mode == .testing else { return nil }
        #else
        guard runtime.allowsLiveServices else { return nil }
        #endif
        self.opening = opening
        self.generation = generation
        self.version = version
        live = runtime.allowsLiveServices
    }

    var current: Bool {
        opening?.shareVersion(generation: generation) == version
            && DataSafetyRuntime.allowsLiveServices == live
    }

    func end(consumed: Bool = false) {
        opening?.endConfirmation(generation: generation, consumed: consumed)
    }
}

@MainActor
final class CollectionExportShareAttempt {
    let ticket: CollectionExportShareTicket
    let item: CollectionExportShareItem
    let anchor: CollectionExportShareAnchor
    weak var handoff: AppRatingHandoffCoordinator?
    var sheet: (any CollectionExportSharePresentation)?
    var mounted = false
    var revoked = false
    var result: CollectionExportShareOutcome?

    init(ticket: CollectionExportShareTicket, item: CollectionExportShareItem,
         anchor: CollectionExportShareAnchor, handoff: AppRatingHandoffCoordinator) {
        self.ticket = ticket
        self.item = item
        self.anchor = anchor
        self.handoff = handoff
    }

    var id: UUID { ticket.id }

    func permits(mounted expected: Bool) -> Bool {
        guard !revoked, result == nil, mounted == expected,
              let handoff, handoff.activeSessionID == id, !handoff.isTransitioning,
              !handoff.hasPendingRequest, !handoff.checkpointFailed,
              !mounted || sheet?.isAttached == true,
              let opening = ticket.opening, anchor.originID == opening.id,
              anchor.accepts(handoff, mounted: mounted), ticket.current,
              opening.isConfirmed else { return false }
        return !revoked && result == nil
    }

    func stopDelivery() {
        item.revoke()
        ticket.end()
    }
}
