//
//  ContentView+DeepLink.swift
//  filmfreaks
//
//  Extracted from ContentView to isolate push deep-link handling.
//

internal import SwiftUI

extension ContentView {

    // MARK: - Push Deep Link (P2.4)

    func handlePushDeepLink(_ userInfo: [AnyHashable: Any]?) {
        guard
            let userInfo,
            let groupId = userInfo["groupId"] as? String
        else { return }

        let trimmed = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if let ctx = GroupContextStore.context(forGroupId: trimmed) {
            if movieStore.currentGroupId != ctx.id {
                movieStore.activateGroup(id: ctx.id, name: ctx.name, refresh: false)
            } else if movieStore.currentGroupName != ctx.name {
                movieStore.currentGroupName = ctx.name
            }
        } else if movieStore.currentGroupId != trimmed {
            movieStore.activateGroup(id: trimmed, name: nil, refresh: false)
        }

        userStore.loadUsers(forGroupId: trimmed)

        let context = movieStore.ratingWriteContext
        Task {
            await groupStore.refresh()
            guard movieStore.ratingWriteContext == context else { return }
            await movieStore.refreshFromCloud(force: true)
            guard movieStore.ratingWriteContext == context else { return }
            await userStore.refreshFromCloud(force: true)
            guard movieStore.ratingWriteContext == context else { return }
            await movieNightStore.refreshFromCloud(groupId: trimmed, force: true)
        }

        route = .activity
    }
}
