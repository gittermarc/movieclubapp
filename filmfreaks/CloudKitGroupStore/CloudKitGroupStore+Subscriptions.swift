//
//  CloudKitGroupStore+Subscriptions.swift
//  filmfreaks
//

import Foundation

extension CloudKitGroupStore {
    func ensureSubscriptions(forOwnedGroups owned: [GroupContext], forSharedGroups shared: [GroupContext]) async {
        guard DataSafetyRuntime.allowsLiveServices else { return }
        await subscriptionManager.ensureSubscriptions(forOwnedGroups: owned)
        await subscriptionManager.ensureSubscriptions(forSharedGroups: shared)
    }
}
