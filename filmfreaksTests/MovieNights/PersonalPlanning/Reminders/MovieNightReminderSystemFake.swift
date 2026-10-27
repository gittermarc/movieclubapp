import Foundation
@testable import filmfreaks

/// All holds ignore task cancellation and delay the actual mutation itself.
/// The queue must await these boundaries, rather than trust a generation check.
@MainActor
final class MovieNightReminderSystemFake: MovieNightNotificationClient {
    enum Failure: Error { case settings, pending, rejected, lostAcknowledgement }
    var authorization: MovieNightNotificationAuthorization = .authorized
    var failSettings = false
    var rejectAdds = false
    var loseAddAcknowledgement = false
    var dropAdds = false
    var failPendingCalls: Set<Int> = []
    var foreignAfterAdd: MovieNightNotificationPending?
    var unconfirmedRemove = false
    var pendingValues: [String: MovieNightNotificationPending] = [:]
    var deliveredValues: [String: MovieNightNotificationPending] = [:]
    var holdNextAdd = false
    var holdNextRemove = false
    private(set) var addCount = 0
    private(set) var pendingReadCount = 0
    private(set) var removeCount = 0
    private(set) var activeMutations = 0
    private(set) var maximumActiveMutations = 0
    private var heldAdd: CheckedContinuation<Void, Never>?
    private var heldRemove: CheckedContinuation<Void, Never>?
    private var addWaiters: [CheckedContinuation<Void, Never>] = []
    private var removeWaiters: [CheckedContinuation<Void, Never>] = []

    func settings() async throws -> MovieNightNotificationAuthorization {
        if failSettings { throw Failure.settings }
        return authorization
    }

    func pending() async throws -> [MovieNightNotificationPending] {
        pendingReadCount += 1
        if failPendingCalls.contains(pendingReadCount) { throw Failure.pending }
        return pendingValues.values.sorted { $0.id < $1.id }
    }

    func delivered() async throws -> [MovieNightNotificationPending] {
        deliveredValues.values.sorted { $0.id < $1.id }
    }

    func add(_ request: MovieNightReminderRequest) async throws {
        beginMutation()
        defer { activeMutations -= 1 }
        addCount += 1
        if holdNextAdd {
            holdNextAdd = false
            await withCheckedContinuation { continuation in
                heldAdd = continuation
                let waiters = addWaiters
                addWaiters.removeAll()
                for waiter in waiters { waiter.resume() }
            }
        }
        if rejectAdds { throw Failure.rejected }
        if !dropAdds {
            pendingValues[request.id] = MovieNightNotificationPending(id: request.id, request: request)
        }
        if let foreignAfterAdd {
            pendingValues[foreignAfterAdd.id] = foreignAfterAdd
            self.foreignAfterAdd = nil
        }
        if loseAddAcknowledgement { throw Failure.lostAcknowledgement }
    }

    func removePending(ids: [String]) async throws {
        beginMutation()
        defer { activeMutations -= 1 }
        removeCount += 1
        if holdNextRemove {
            holdNextRemove = false
            await withCheckedContinuation { continuation in
                heldRemove = continuation
                let waiters = removeWaiters
                removeWaiters.removeAll()
                for waiter in waiters { waiter.resume() }
            }
        }
        if unconfirmedRemove { throw Failure.pending }
        for id in ids { pendingValues.removeValue(forKey: id) }
    }

    func removeDelivered(ids: [String]) async throws {
        beginMutation()
        defer { activeMutations -= 1 }
        for id in ids { deliveredValues.removeValue(forKey: id) }
    }

    func waitForHeldAdd() async {
        guard heldAdd == nil else { return }
        await withCheckedContinuation { addWaiters.append($0) }
    }

    func waitForHeldRemove() async {
        guard heldRemove == nil else { return }
        await withCheckedContinuation { removeWaiters.append($0) }
    }

    func finishAdd() {
        let continuation = heldAdd
        heldAdd = nil
        continuation?.resume()
    }

    func finishRemove() {
        let continuation = heldRemove
        heldRemove = nil
        continuation?.resume()
    }

    private func beginMutation() {
        activeMutations += 1
        maximumActiveMutations = max(maximumActiveMutations, activeMutations)
    }
}
