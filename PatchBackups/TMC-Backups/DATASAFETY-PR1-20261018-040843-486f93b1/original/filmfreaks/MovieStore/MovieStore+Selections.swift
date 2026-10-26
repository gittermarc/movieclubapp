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
        ratingGroupActivationID = UUID()
        defaults.set(currentGroupId, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        addOrUpdateCurrentGroupInKnownGroups()

        // Load per-group sync meta (pending, last sync, last error)
        loadSyncMetaForCurrentGroup()
    }

    func handleCurrentGroupNameDidSet() {
        defaults.set(currentGroupName, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupName)
        addOrUpdateCurrentGroupInKnownGroups()
    }

    // MARK: - Gruppen API

    func createNewGroup(withName name: String) {
        let newId = UUID().uuidString

        currentGroupId = newId
        currentGroupName = name

        // Neue Gruppe startet leer – wir laden trotzdem den lokalen Cache,
        // damit die Persistenz group-scoped sauber greift.
        loadLocalCache(for: newId)

        print("MovieStore: created NEW EMPTY group '\(name)' with id \(newId)")

        addOrUpdateCurrentGroupInKnownGroups()
    }

    func joinGroup(withInviteCode code: String) {
        currentGroupId = code
        currentGroupName = currentGroupName

        // Erst lokal (schnell), danach Cloud (Autorität)
        loadLocalCache(for: code)

        addOrUpdateCurrentGroupInKnownGroups()

        if automaticallyStartCloudSync { Task { await self.loadFromCloud() } }
    }

    /// Aktiviert eine CloudKit-Sharing Gruppe (private/shared DB) als aktuelle Gruppe.
    func activateCloudGroup(_ group: GroupContext) {
        currentGroupId = group.id
        currentGroupName = group.name

        // Erst lokal (schnell), danach Cloud (Autorität)
        loadLocalCache(for: group.id)
        addOrUpdateCurrentGroupInKnownGroups()

        if automaticallyStartCloudSync { Task { await self.loadFromCloud() } }
    }

    func leaveCurrentGroup() {
        guard let oldId = currentGroupId else { return }

        print("MovieStore: leaving group with id \(oldId)")

        knownGroups.removeAll { $0.id == oldId }
        activateLocalGroup()
    }

    func activateLocalGroup() {
        currentGroupId = nil
        currentGroupName = nil

        // Fallback auf die lokale Standardgruppe – danach (best effort) Cloud-Reload.
        loadLocalCache(for: nil)

        if automaticallyStartCloudSync { Task { await self.loadFromCloud() } }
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

    static func loadKnownGroups(defaults: UserDefaults = .standard) -> [GroupInfo] {
        guard let data = defaults.data(forKey: GroupScopedStorage.UserDefaultsKey.knownGroups),
              let decoded = try? JSONDecoder().decode([GroupInfo].self, from: data) else {
            return []
        }
        return decoded
    }
}

private extension MovieStore {
    func loadLocalCache(for groupId: String?) {
        isApplyingCloudUpdate = true
        loadMovieCaches(groupId: groupId)
        isApplyingCloudUpdate = false
        restorePendingRatings(groupId: groupId)
        restorePendingMovieCloudWritesForCurrentGroup()
    }

}
