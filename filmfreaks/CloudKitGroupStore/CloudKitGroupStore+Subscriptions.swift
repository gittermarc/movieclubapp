//
//  CloudKitGroupStore+Subscriptions.swift
//  filmfreaks
//

import Foundation

extension CloudKitGroupStore {
    func ensureSubscriptions(forOwnedGroups owned: [GroupContext], forSharedGroups shared: [GroupContext],
                             ticket: GroupDiscoveryTicket? = nil) async {
        guard DataSafetyRuntime.allowsLiveServices else { return }
        let ticket = ticket ?? discoveryTicket
        guard isCurrent(ticket) else { return }
        await subscriptionManager.ensureSubscriptions(forOwnedGroups: owned)
        guard isCurrent(ticket) else { return }
        await subscriptionManager.ensureSubscriptions(forSharedGroups: shared)
    }
}
