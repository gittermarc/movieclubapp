import Foundation
import Combine

/// Process-wide delivery, separate from each window's navigation and readiness.
/// Enqueue precedes NotificationCenter delivery so splash/quickstart lose nothing.
@MainActor
final class AppPushInbox: ObservableObject {
    static let shared = AppPushInbox()

    nonisolated struct Request: Identifiable, Equatable, Sendable {
        let id: UUID
        let groupID: String
        let kind: String?
        let movieID: UUID?
        let eventID: UUID?
        let reviewerID: UUID?
    }

    private struct Claim {
        let windowID: UUID
        let request: Request
    }

    @Published private(set) var revision = 0
    @Published private(set) var deliveryPaused = false
    let handoffs = AppWindowRatingHandoffs()
    private var pending: [Request] = []
    private var activeClaim: Claim?
    private var isWaitingForRefresh = false

    var pendingCount: Int { pending.count + (activeClaim == nil ? 0 : 1) }

    @discardableResult
    func enqueue(groupID: String, kind: String? = nil, movieID: UUID? = nil,
                 eventID: UUID? = nil, reviewerID: UUID? = nil) -> Request? {
        let trimmed = groupID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let request = Request(id: UUID(), groupID: trimmed, kind: kind,
                              movieID: movieID, eventID: eventID, reviewerID: reviewerID)
        pending.append(request)
        revision &+= 1
        return request
    }

    /// Exactly one ready window may own the next push, including during draft handoff.
    func claim(windowID: UUID, isReady: Bool) -> Request? {
        guard isReady, !deliveryPaused, activeClaim == nil, !pending.isEmpty else { return nil }
        let request = pending.removeFirst()
        activeClaim = Claim(windowID: windowID, request: request)
        return request
    }

    func complete(requestID: UUID, windowID: UUID) {
        guard activeClaim?.windowID == windowID, activeClaim?.request.id == requestID else { return }
        activeClaim = nil
        revision &+= 1
    }

    /// A disappearing window returns unprocessed work for another ready window.
    func release(windowID: UUID, pauseDelivery: Bool = false, waitingForRefresh: Bool = false) {
        guard let activeClaim, activeClaim.windowID == windowID else { return }
        pending.insert(activeClaim.request, at: 0)
        self.activeClaim = nil
        if pauseDelivery {
            deliveryPaused = true
            isWaitingForRefresh = waitingForRefresh
        }
        handoffs.cancel(id: activeClaim.request.id)
        revision &+= 1
    }

    func resumeDelivery() {
        guard deliveryPaused else { return }
        deliveryPaused = false
        isWaitingForRefresh = false
        revision &+= 1
    }

    /// A successful app-owned retry resumes only refresh-blocked delivery. An
    /// editor's failed checkpoint still requires its existing explicit retry.
    func resumeDeliveryAfterRefresh() {
        guard isWaitingForRefresh else { return }
        resumeDelivery()
    }

    @discardableResult
    func handoffForPush(
        request: Request,
        windowID: UUID,
        then operation: @escaping @MainActor () -> Void,
        onCancel: @escaping @MainActor () -> Void
    ) -> Bool {
        guard activeClaim?.windowID == windowID, activeClaim?.request.id == request.id else { return false }
        handoffs.request(operation, onCancel: onCancel, id: request.id)
        return true
    }
}
