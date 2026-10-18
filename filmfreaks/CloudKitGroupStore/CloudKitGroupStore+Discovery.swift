import Foundation
import CloudKit

extension CloudKitGroupStore {
    var discoveryTicket: GroupDiscoveryTicket {
        GroupDiscoveryTicket(requestID: discoveryRequestID, runtimeID: discoveryRuntimeID,
                             contextRevision: GroupContextStore.revision(defaults: defaults))
    }

    func isCurrent(_ ticket: GroupDiscoveryTicket) -> Bool {
        ticket == discoveryTicket && !Task.isCancelled
    }

    func canUseCloudActions(for context: GroupContext) -> Bool {
        discovery.isCurrent && discovery.ticket == discoveryTicket &&
        discovery.account == .available && discovery.entry(for: context.id)?.context == context &&
        discovery.availability(for: context.id) == .verified
    }

    /// Invalidates account-session authority without deleting any local metadata or drafts.
    func invalidateDiscoverySession() {
        discoveryRuntimeID = UUID()
        invalidateDiscoveryMetadata()
    }

    /// Routing mutations revoke old requests, but are not an iCloud account change.
    func invalidateDiscoveryMetadata() {
        discoveryRequestID = UUID()
        discovery = initialDiscovery(ticket: discoveryTicket)
        updateDisplayedGroups()
    }

    @discardableResult
    func refresh() async -> GroupDiscoveryResult {
        discoveryRequestID = UUID()
        let ticket = discoveryTicket
        var loading = initialDiscovery(ticket: ticket)
        loading.phase = .loading
        discovery = loading
        updateDisplayedGroups()

        var result = await readDiscovery(ticket: ticket)
        guard isCurrent(ticket) else {
            result.isCurrent = false
            let currentTicket = discoveryTicket
            if ticket.requestID == currentTicket.requestID, ticket.runtimeID == currentTicket.runtimeID {
                var invalidated = initialDiscovery(ticket: currentTicket)
                invalidated.phase = .failed
                invalidated.accountProblem = GroupDiscoveryFailure(kind: .temporary,
                    message: "Die Gruppenprüfung wurde abgebrochen oder ihr Kontext hat sich geändert. Bitte versuche es erneut.")
                discovery = invalidated
                updateDisplayedGroups()
            }
            return result
        }

        // All synchronous writes are one publication boundary. Our own upserts advance
        // metadata revision; no asynchronous old result can reinsert a removed context.
        let verified = result.owned.verifiedContexts + result.shared.verifiedContexts
        for context in verified {
            GroupContextStore.upsert(context, defaults: defaults, notificationCenter: notifications)
        }
        result.ticket = discoveryTicket
        discovery = result
        updateDisplayedGroups()

        if hasLiveDiscoveryReader && result.account == .available {
            let publishedTicket = result.ticket
            let owned = result.owned.verifiedContexts
            let shared = result.shared.verifiedContexts
            Task { [weak self] in
                guard let self, self.isCurrent(publishedTicket) else { return }
                await self.ensureSubscriptions(forOwnedGroups: owned, forSharedGroups: shared, ticket: publishedTicket)
                guard self.isCurrent(publishedTicket) else { return }
                for context in owned {
                    guard self.isCurrent(publishedTicket) else { return }
                    await self.repairShareHierarchyIfNeeded(for: context)
                }
            }
        }
        return result
    }

    /// Shared read-only discovery engine. Push admission may use it without side effects.
    func readDiscovery(ticket: GroupDiscoveryTicket) async -> GroupDiscoveryResult {
        var result = initialDiscovery(ticket: ticket)
        do {
            result.account = try await discoveryReader.accountStatus()
            guard isCurrent(ticket) else { return superseded(result) }
            if let problem = GroupDiscoveryFailure.account(result.account) {
                result.accountProblem = problem
                result.phase = .failed
                return result
            }
            let cached = cachedDiscoveryContexts()
            result.owned = await GroupDiscoveryLoader.loadScope(.private, reader: discoveryReader,
                cached: cached.filter { $0.scope == .private }, isCurrent: { self.isCurrent(ticket) })
            guard isCurrent(ticket) else { return superseded(result) }
            result.shared = await GroupDiscoveryLoader.loadScope(.shared, reader: discoveryReader,
                cached: cached.filter { $0.scope == .shared }, isCurrent: { self.isCurrent(ticket) })
            guard isCurrent(ticket) else { return superseded(result) }
            if result.owned.isComplete && result.shared.isComplete {
                result.phase = .loaded
            } else if result.owned.isComplete || result.shared.isComplete ||
                        result.entries.contains(where: { $0.availability == .verified }) {
                result.phase = .partial
            } else {
                result.phase = .failed
            }
        } catch {
            guard isCurrent(ticket) else { return superseded(result) }
            result.accountProblem = GroupDiscoveryFailure.describing(error)
            result.phase = .failed
        }
        return result
    }

    func cachedDiscoveryContexts() -> [GroupContext] {
        GroupContextStore.all(defaults: defaults).filter { GroupDiscoveryValidation.isValid($0) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func initialDiscovery(ticket: GroupDiscoveryTicket) -> GroupDiscoveryResult {
        var result = GroupDiscoveryResult(ticket: ticket)
        for context in cachedDiscoveryContexts() {
            let entry = GroupDiscoveryEntry(context: context, availability: .lastKnown)
            if context.scope == .private { result.owned.entries.append(entry) }
            else { result.shared.entries.append(entry) }
        }
        return result
    }

    func updateDisplayedGroups() {
        ownedGroups = discovery.owned.entries.map(\.context)
        sharedGroups = discovery.shared.entries.map(\.context)
    }

    private func superseded(_ result: GroupDiscoveryResult) -> GroupDiscoveryResult {
        var result = result
        result.isCurrent = false
        return result
    }
}
