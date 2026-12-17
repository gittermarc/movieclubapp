//
//  UserStore+Selection.swift
//  filmfreaks
//
//  Split from UserStore.swift
//

import Foundation

/// The legacy identity used for notification suppression is separate from the
/// per-group selection and its revision. Both reads and writes share one owner.
@MainActor
protocol UserStoreNotificationIdentity {
    var id: UUID? { get }
    var name: String? { get }
    func update(id: UUID?, name: String?)
}

@MainActor
struct DefaultsNotificationIdentity: UserStoreNotificationIdentity {
    let defaults: UserDefaults

    var id: UUID? { CurrentUserIdentityStore.currentUserId(defaults: defaults) }
    var name: String? { CurrentUserIdentityStore.currentUserName(defaults: defaults) }

    func update(id: UUID?, name: String?) {
        CurrentUserIdentityStore.setCurrentUser(id: id, name: name, defaults: defaults)
    }
}

extension UserStore {

    // MARK: - Public selection / group loading API

    /// Wird aufgerufen, wenn die Gruppe wechselt (neue Gruppe / join / wechseln)
    func loadUsers(forGroupId groupId: String?, refresh: Bool = true) {
        if CloudKitRouting.normalizedGroupId(currentGroupId) == CloudKitRouting.normalizedGroupId(groupId) {
            // Ordinary refreshes must preserve the live profile and in-memory local state.
            if refresh, useCloud, CloudKitRouting.normalizedGroupId(groupId) != nil {
                if let requestAppRefresh { requestAppRefresh() }
                else { Task { await self.refreshFromCloud(force: true) } }
            }
            return
        }
        activeRefreshContext = nil
        currentGroupId = groupId

        // Switch the displayed sync status immediately when the group changes.
        applySyncStatusForCurrentGroup()

        // Erst lokal laden (schnelle UI), dann Cloud (Autorität für Gruppen).
        isApplyingCloudUpdate = true
        users = persistence.loadUsers(groupId: groupId)
        isApplyingCloudUpdate = false

        // Lokale Änderungen dürfen durch einen frühen Cloud-Fetch nicht wieder verschwinden.
        restorePendingMemberCloudWrites(forGroupId: groupId)

        // Restore the previously selected user for this group (fallback: first user).
        restoreSelection(forGroupId: groupId)

        // Für Gruppen: direkt Cloud-Fetch.
        if refresh, useCloud, let gid = groupId, !gid.isEmpty {
            if let requestAppRefresh { requestAppRefresh() }
            else { Task { await self.refreshFromCloud(force: true) } }
        }
    }

    /// Called by the app owner after the MovieStore activation has actually completed.
    func activate(context: MovieRatingWriteContext) {
        guard contextProvider.map({ $0() == context }) ?? true else { return }
        if CloudKitRouting.normalizedGroupId(currentGroupId) != CloudKitRouting.normalizedGroupId(context.groupId) {
            loadUsers(forGroupId: context.groupId, refresh: false)
        }
        guard activeRefreshContext != context else { return }
        activeRefreshContext = context
        groupActivationID = UUID()
    }

    func invalidateRefreshSession() {
        reminderDomainDidChange?(.memberSourceInvalidated)
        refreshSessionID = UUID()
        memberRefreshReceipt = nil
        lastRefreshAt = nil
    }

    // MARK: - Cloud apply

    func applyCloudUsers(members: [CloudKitUserStore.CloudMember], groupId: String) {
        let previousSelectedId = selectedUser?.id
        let previousSelectedName = selectedUser?.name
        let currentMemberIds = Set(members.map(\.id))

        // A remotely deleted member must not leave an orphaned profile image behind locally.
        for localMember in users where currentMemberIds.contains(localMember.id) == false {
            try? avatarStorage.removeAvatar(memberId: localMember.id, groupId: groupId)
        }

        for member in members {
            reconcileAvatarCache(
                for: member,
                previousAvatarVersion: users.first(where: { $0.id == member.id })?.avatarVersion,
                groupId: groupId
            )
        }

        let cloudUsers: [User] = members
            .map {
                User(
                    id: $0.id,
                    name: $0.name,
                    avatarVersion: $0.avatarVersion
                )
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        isApplyingCloudUpdate = true
        users = cloudUsers
        isApplyingCloudUpdate = false

        // Persist cloud-applied state so members are still available offline / after app restart.
        persistence.saveUsers(cloudUsers, groupId: groupId)

        if restoreLaunchMember(for: groupId) { return }
        if let prevId = previousSelectedId,
           let match = users.first(where: { $0.id == prevId }) {
            selectedUser = match
            return
        }

        if let prevName = previousSelectedName,
           let match = users.first(where: { $0.name.caseInsensitiveCompare(prevName) == .orderedSame }) {
            selectedUser = match
            return
        }

        // If previous selection is missing (e.g. user deleted / id changed), fall back to persisted selection.
        restoreSelection(forGroupId: groupId)
    }

    // MARK: - Selection restore

    private func restoreLaunchMember(for groupID: String?) -> Bool {
        guard let saved = launchSelection?.current, saved.groupID == groupID else { return false }
        resolvingLaunchMember = true
        defer { resolvingLaunchMember = false }
        selectedUser = users.first { $0.id == saved.memberID }
        return true
    }

    func restoreSelection(forGroupId groupId: String?) {
        if restoreLaunchMember(for: groupId) { return }
        guard !users.isEmpty else {
            selectedUser = nil
            return
        }

        // 1) Per-group persisted selection (the new canonical source)
        if let storedId = SelectedUserSelectionStore.selectedUserId(groupId: groupId, defaults: defaults),
           let match = users.first(where: { $0.id == storedId }) {
            selectedUser = match
            return
        }

        if let storedName = SelectedUserSelectionStore.selectedUserName(groupId: groupId, defaults: defaults) {
            let trimmed = storedName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty,
               let match = users.first(where: { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) {
                selectedUser = match
                return
            }
        }

        // 2) Legacy fallback: global "current user" (used by notifications). If it matches this group's users,
        // we treat it as the selection and automatically migrate it into the per-group store via didSet.
        if let legacyId = notificationIdentity.id,
           let match = users.first(where: { $0.id == legacyId }) {
            selectedUser = match
            return
        }

        if let legacyName = notificationIdentity.name {
            let trimmed = legacyName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty,
               let match = users.first(where: { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) {
                selectedUser = match
                return
            }
        }

        // 3) Fallback
        selectedUser = users.first
    }
}
