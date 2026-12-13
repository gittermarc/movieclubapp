//
//  MovieStore+Selections.swift
//  filmfreaks
//
//  Created by Marc Fechner on 19.02.26.
//

import Foundation

internal extension MovieStore {

    // MARK: - Published didSet handlers

    func handleCurrentGroupIdDidSet() {
        invalidateOptionalMovieMetadata()
        // Logical groups keep separate source tokens even when legacy models
        // share identical UUIDs and an absent movie.groupId.
        optionalMetadataSources.selectGroup(currentGroupId)
        cancelMovieCacheRecovery()
        ratingGroupActivationID = UUID()
        lastRefreshAt = nil
        defaults.set(currentGroupId, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        // A direct assignment is an activation too. Never keep the previous
        // group's arrays under a newly persisted group identifier.
        currentGroupName = knownGroups.first { $0.id == currentGroupId }?.name
        launchSelection?.select(groupID: currentGroupId, name: currentGroupName)
        loadLocalCache(for: currentGroupId)
        addOrUpdateCurrentGroupInKnownGroups()

        // Load per-group sync meta (pending, last sync, last error)
        loadSyncMetaForCurrentGroup()
        contextDidActivate?(ratingWriteContext)
    }

    func handleCurrentGroupNameDidSet() {
        defaults.set(currentGroupName, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupName)
        launchSelection?.rename(groupID: currentGroupId, name: currentGroupName)
        addOrUpdateCurrentGroupInKnownGroups()
    }

    // MARK: - Gruppen API

    func createNewGroup(withName name: String) {
        let newId = UUID().uuidString

        currentGroupId = newId
        currentGroupName = name

        print("MovieStore: created NEW EMPTY group '\(name)' with id \(newId)")

        addOrUpdateCurrentGroupInKnownGroups()
    }

    func joinGroup(withInviteCode code: String) {
        activateGroup(id: code, name: knownGroups.first { $0.id == code }?.name)
    }

    /// Aktiviert eine CloudKit-Sharing Gruppe (private/shared DB) als aktuelle Gruppe.
    func activateCloudGroup(_ group: GroupContext) {
        activateGroup(id: group.id, name: group.name)
    }

    /// Shared activation entry for persisted contexts and legacy/deep-link IDs.
    /// The ID observer synchronously adopts cache, queue and activation together.
    func activateGroup(id: String?, name: String?, refresh: Bool = true) {
        currentGroupId = id
        currentGroupName = name
        if refresh, !isRepairingMovieCache, let requestAppRefresh {
            requestAppRefresh()
        } else if refresh, automaticallyStartCloudSync, automaticallyLoadInitialCloudData, !isRepairingMovieCache {
            let context = ratingWriteContext
            Task {
                guard self.ratingWriteContext == context else { return }
                await self.loadFromCloud()
            }
        }
    }

    func leaveCurrentGroup() {
        guard let oldId = currentGroupId else { return }

        print("MovieStore: leaving group with id \(oldId)")

        knownGroups.removeAll { $0.id == oldId }
        activateLocalGroup()
    }

    func activateLocalGroup() {
        activateGroup(id: nil, name: nil)
    }

    func addOrUpdateCurrentGroupInKnownGroups() {
        guard let id = currentGroupId else { return }

        if let index = knownGroups.firstIndex(where: { $0.id == id }) {
            if let name = currentGroupName, !name.isEmpty, knownGroups[index].name != name {
                knownGroups[index].name = name
            }
        } else {
            let info = GroupInfo(id: id, name: currentGroupName)
            knownGroups.append(info)
        }
    }

    // MARK: - bekannte Gruppen verwalten

    func saveKnownGroups() {
        if let data = try? JSONEncoder().encode(knownGroups) {
            defaults.set(data, forKey: GroupScopedStorage.UserDefaultsKey.knownGroups)
        }
    }

    static func loadKnownGroups(defaults: UserDefaults = DataSafetyRuntime.defaults) -> [GroupInfo] {
        guard let data = defaults.data(forKey: GroupScopedStorage.UserDefaultsKey.knownGroups),
              let decoded = try? JSONDecoder().decode([GroupInfo].self, from: data) else {
            return []
        }
        return decoded
    }
}

private extension MovieStore {
    func loadLocalCache(for groupId: String?) {
        let previous = isApplyingCloudUpdate
        isApplyingCloudUpdate = true
        loadMovieCaches(groupId: groupId)
        isApplyingCloudUpdate = previous
        restorePendingRatings(groupId: groupId)
        if cacheLoadErrors[groupKey(groupId)] == nil {
            restorePendingMovieCloudWritesForCurrentGroup()
        }
    }

}
