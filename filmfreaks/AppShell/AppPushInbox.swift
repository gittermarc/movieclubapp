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
        var personalReminder: MovieNightReminderOpeningContext? = nil
    }

    private struct Claim {
        let windowID: UUID
        let request: Request
    }

    @Published private(set) var revision = 0
    @Published private(set) var deliveryPaused = false
    let handoffs = AppWindowRatingHandoffs()
    let reminderOpenings = MovieNightReminderOpeningAttempts()
    private var pending: [Request] = []
    private var activeClaim: Claim?
    private var isWaitingForRefresh = false
    private var reminderDeliveries: Set<String> = []

    var pendingCount: Int { pending.count + (activeClaim == nil ? 0 : 1) }
    var nextRequest: Request? { pending.first }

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

    /// App- and scene-delegate delivery of the same opening is one process-wide
    /// request. A different choice/generation is a different delivery.
    @discardableResult
    func enqueuePersonalReminder(_ context: MovieNightReminderOpeningContext) -> Request? {
        guard reminderDeliveries.insert(context.deliveryIdentity).inserted else { return nil }
        return appendPersonalReminder(context)
    }

    /// Only an explicit retry from the UI receives fresh navigation rights.
    /// Delegate duplicates must continue to use enqueuePersonalReminder.
    @discardableResult
    func retryPersonalReminder(_ context: MovieNightReminderOpeningContext) -> Request {
        appendPersonalReminder(context)
    }

    private func appendPersonalReminder(_ context: MovieNightReminderOpeningContext) -> Request {
        let request = Request(id: UUID(), groupID: context.payload.groupID,
            kind: "personalMovieNightReminder", movieID: nil, eventID: context.payload.eventID,
            reviewerID: nil, personalReminder: context)
        pending.append(request)
        revision &+= 1
        return request
    }

    /// Unknown local data keeps a personal delivery buffered even in an
    /// otherwise ready window. A completed read failure can be explained.
    func claimForShell(windowID: UUID, isReady: Bool, nights: MovieNightStore) -> Request? {
        if nextRequest?.personalReminder != nil, !nights.isLoaded, nights.localPersistenceError == nil {
            return nil
        }
        return claim(windowID: windowID, isReady: isReady)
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
        reminderOpenings.complete(requestID: requestID)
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
