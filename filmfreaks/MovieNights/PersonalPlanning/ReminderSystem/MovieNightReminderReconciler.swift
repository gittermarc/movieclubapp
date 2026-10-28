import Combine
import Foundation

/// The sole process queue for every personal reminder OS mutation. An in-flight
/// non-cooperative call is never cancelled: its actual effect completes before
/// the newest desired state can replace or compensate it, even with a stable ID.
@MainActor
final class MovieNightReminderReconciler: ObservableObject {
    typealias Prepare = @MainActor (Int) async throws -> MovieNightReminderPlan?

    @Published private(set) var state = MovieNightReminderSystemState()
    private let client: any MovieNightNotificationClient
    private let now: @MainActor () -> Date
    private let didAccept: @MainActor (MovieNightReminderDeliveryReceipt) throws -> Void
    private var revision: UInt64 = 0
    private var queued: Job?
    private var worker: Task<Void, Never>?
    private var idleWaiters: [CheckedContinuation<Void, Never>] = []
    private var accepted: [String: MovieNightReminderDeliveryReceipt] = [:]
    private var pendingRemovalDebt: Set<String> = []
    private var deliveredRemovalDebt: Set<String> = []

    private struct Job {
        let revision: UInt64
        let prepare: Prepare
        let allowsScheduling: Bool
    }

    init(client: any MovieNightNotificationClient,
         now: @escaping @MainActor () -> Date = Date.init,
         didAccept: @escaping @MainActor (MovieNightReminderDeliveryReceipt) throws -> Void = { _ in }) {
        self.client = client
        self.now = now
        self.didAccept = didAccept
    }

    /// All windows and triggers join this queue. Only the most recent merged
    /// follow-up is retained; preparing it must confirm durable wishes first.
    func request(prepare: @escaping Prepare, allowsScheduling: Bool = true) {
        revision &+= 1
        queued = Job(revision: revision, prepare: prepare, allowsScheduling: allowsScheduling)
        guard worker == nil else { return }
        worker = Task { [weak self] in
            guard let self else { return }
            await self.drain()
        }
    }

    func waitUntilIdle() async {
        guard worker != nil else { return }
        await withCheckedContinuation { idleWaiters.append($0) }
    }

    private func drain() async {
        while let job = queued {
            queued = nil
            await reconcile(job)
        }
        worker = nil
        let waiters = idleWaiters
        idleWaiters.removeAll()
        for waiter in waiters { waiter.resume() }
    }

    private func reconcile(_ job: Job) async {
        var next = MovieNightReminderSystemState(phase: .reconciling)
        state = next
        // One initial application plus at most one verification repair. A new
        // outer trigger can try again; no self-sustaining background retry loop.
        for pass in 0..<2 {
            let pending: [MovieNightNotificationPending]
            let delivered: [MovieNightNotificationPending]
            do {
                pending = try await client.pending()
                guard isCurrent(job) else { return }
                delivered = try await client.delivered()
                guard isCurrent(job) else { return }
            } catch {
                guard isCurrent(job) else { return }
                next.issues.append("Der Mitteilungsbestand konnte nicht gelesen werden: \(error.localizedDescription)")
                next.phase = .failed
                publish(next)
                return
            }

            var settingsReadable = true
            do {
                next.authorization = try await client.settings()
            } catch {
                settingsReadable = false
                next.authorization = nil
                next.issues.append("Die Mitteilungsberechtigung konnte nicht gelesen werden: \(error.localizedDescription)")
            }
            guard isCurrent(job) else { return }

            let foreignCount = pending.filter { !isManaged($0) }.count
            do {
                next.plan = try await job.prepare(foreignCount)
            } catch {
                next.plan = nil
                next.issues.append("Der Erinnerungswunsch konnte nicht dauerhaft geprüft werden: \(error.localizedDescription)")
            }
            guard isCurrent(job) else { return }

            let explicitlyPaused = !job.allowsScheduling || next.plan == nil
            let authorized = next.authorization?.permitsScheduling == true
            let requests = next.plan?.requests ?? []
            let future = requests.filter { $0.fireDate > now() }
            if future.count != requests.count {
                appendIssue("Ein vergangener Erinnerungszeitpunkt wird nicht nachgeholt.", to: &next)
            }
            let canSchedule = !explicitlyPaused && settingsReadable && authorized
            let desired = canSchedule ? future : []
            let desiredByID = Dictionary(uniqueKeysWithValues: desired.map { ($0.id, $0) })
            // A settings read failure is not denial: preserve still-desired
            // known requests. An explicit Off or contradictory durable source
            // must nevertheless invalidate an older request without permission.
            let retained = !settingsReadable && !explicitlyPaused ? future : desired
            let retainedByID = Dictionary(uniqueKeysWithValues: retained.map { ($0.id, $0) })
            confirmRemovalDebt(pending: pending, delivered: delivered)
            let removePending = pending.filter {
                isManaged($0)
                    && (retainedByID[$0.id] == nil || retainedByID[$0.id] != $0.request)
            }.map(\.id)
            let removeDelivered = delivered.filter {
                isManaged($0)
                    && (retainedByID[$0.id] == nil || retainedByID[$0.id] != $0.request)
            }.map(\.id)

            let pendingRemovals = Set(removePending).union(pendingRemovalDebt).sorted()
            if !pendingRemovals.isEmpty {
                pendingRemovalDebt.formUnion(pendingRemovals)
                do {
                    try await client.removePending(ids: pendingRemovals)
                    pendingRemovalDebt.subtract(pendingRemovals)
                    for id in pendingRemovals { accepted.removeValue(forKey: id) }
                } catch {
                    appendIssue("Das Entfernen einer Systemerinnerung ist noch nicht bestätigt: \(error.localizedDescription)", to: &next)
                }
                guard isCurrent(job) else { return }
            }
            let deliveredRemovals = Set(removeDelivered).union(deliveredRemovalDebt).sorted()
            if !deliveredRemovals.isEmpty {
                deliveredRemovalDebt.formUnion(deliveredRemovals)
                do {
                    try await client.removeDelivered(ids: deliveredRemovals)
                    deliveredRemovalDebt.subtract(deliveredRemovals)
                } catch {
                    appendIssue("Das Entfernen einer angezeigten Erinnerung ist noch nicht bestätigt: \(error.localizedDescription)", to: &next)
                }
                guard isCurrent(job) else { return }
            }
            for request in desired {
                guard isCurrent(job) else { return }
                guard !pending.contains(where: { $0.id == request.id && !isManaged($0) }) else {
                    appendIssue("Ein unbekannter Systemauftrag mit derselben Kennung bleibt unverändert.", to: &next)
                    continue
                }
                guard pendingRemovalDebt.isEmpty, !deliveredRemovalDebt.contains(request.id) else {
                    appendIssue("Eine frühere Entfernung muss vor dem erneuten Einplanen bestätigt werden.", to: &next)
                    continue
                }
                guard request.fireDate > now() else {
                    appendIssue("Ein vergangener Erinnerungszeitpunkt wird nicht nachgeholt.", to: &next)
                    continue
                }
                if !pendingRemovals.contains(request.id),
                   pending.contains(where: { $0.id == request.id && $0.request == request }) { continue }
                do {
                    try await client.add(request)
                    // Acceptance belongs to the actual returned operation, even
                    // if a later revision is already waiting to compensate it.
                    let receipt = MovieNightReminderDeliveryReceipt(
                        requestID: request.id, payload: request.payload, confirmedAt: now())
                    accepted[request.id] = receipt
                    // Persist the actual returned OS acceptance even when a
                    // newer queued revision will subsequently compensate it.
                    // Failure does not claim that the OS add was rolled back.
                    do { try didAccept(receipt) }
                    catch {
                        appendIssue("Das System hat die Erinnerung angenommen, ihr persönlicher Beleg konnte aber nicht dauerhaft bestätigt werden: \(error.localizedDescription)", to: &next)
                    }
                } catch {
                    appendIssue("Die Systemannahme ist nicht bestätigt: \(error.localizedDescription)", to: &next)
                }
                guard isCurrent(job) else { return }
            }
            guard isCurrent(job) else { return }

            do {
                let verified = try await client.pending()
                guard isCurrent(job) else { return }
                let verifiedDelivered = try await client.delivered()
                guard isCurrent(job) else { return }
                next.confirmedPending = verified.compactMap { item in
                    guard let request = item.request, desiredByID[item.id] == request,
                          request.fireDate > now() else { return nil }
                    return request
                }.sorted { $0.id < $1.id }
                next.pendingObservedAt = now()
                confirmRemovalDebt(pending: verified, delivered: verifiedDelivered)
                let owned = verified.filter { isManaged($0) }
                let pendingMatches = owned.count == desired.count && owned.allSatisfy {
                    desiredByID[$0.id] == $0.request && $0.request != nil
                } && pendingRemovalDebt.isEmpty && desired.allSatisfy { $0.fireDate > now() }
                    && verified.filter({ !isManaged($0) }).count == foreignCount
                let deliveredMatches = verifiedDelivered.allSatisfy {
                    !isManaged($0)
                        || (desiredByID[$0.id] != nil && desiredByID[$0.id] == $0.request)
                } && deliveredRemovalDebt.isEmpty
                if !settingsReadable && !explicitlyPaused {
                    next.phase = .blocked
                    publish(next)
                    return
                }
                if pendingMatches && deliveredMatches {
                    let pausedWishes = next.plan?.outcomes.contains {
                        $0.deferredByCapacity || (!$0.state.isTerminal && $0.state != .ready)
                    } == true
                    next.phase = canSchedule && future.count == requests.count && !pausedWishes
                        ? .synchronized : .blocked
                    if next.plan == nil {
                        appendIssue("Die persönliche Erinnerungsablage ist blockiert. Wünsche bleiben erhalten.", to: &next)
                    } else if !job.allowsScheduling {
                        appendIssue("Erinnerungen sind bis zur erneuten Bestätigung des Zugriffs pausiert.", to: &next)
                    } else if !authorized {
                        appendIssue("Mitteilungen sind vom System derzeit nicht erlaubt.", to: &next)
                    } else if pausedWishes {
                        appendIssue("Einzelne Erinnerungswünsche sind pausiert, ungeklärt oder wegen des Budgets zurückgestellt.", to: &next)
                    }
                    publish(next)
                    return
                }
            } catch {
                guard isCurrent(job) else { return }
                appendIssue("Der Systembestand konnte nach dem Abgleich nicht bestätigt werden: \(error.localizedDescription)", to: &next)
                next.confirmedPending = []
                next.pendingObservedAt = nil
            }
            if pass == 1 {
                appendIssue("Der Systembestand weicht weiter ab. Ein neuer äußerer Auslöser kann den Abgleich erneut versuchen.", to: &next)
                next.phase = .failed
                publish(next)
            }
        }
    }

    private func isCurrent(_ job: Job) -> Bool { revision == job.revision }

    private func isManaged(_ item: MovieNightNotificationPending) -> Bool {
        MovieNightReminderNamespace.owns(item.id) && item.request?.id == item.id
    }

    private func confirmRemovalDebt(pending: [MovieNightNotificationPending],
                                    delivered: [MovieNightNotificationPending]) {
        let pendingIDs = Set(pending.map(\.id))
        let deliveredIDs = Set(delivered.map(\.id))
        let resolved = pendingRemovalDebt.subtracting(pendingIDs)
        for id in resolved { accepted.removeValue(forKey: id) }
        pendingRemovalDebt.formIntersection(pendingIDs)
        deliveredRemovalDebt.formIntersection(deliveredIDs)
    }

    private func appendIssue(_ issue: String, to value: inout MovieNightReminderSystemState) {
        if !value.issues.contains(issue) { value.issues.append(issue) }
    }

    private func publish(_ value: MovieNightReminderSystemState) {
        var result = value
        result.successfulAdds = accepted.values.sorted { $0.requestID < $1.requestID }
        state = result
    }
}
