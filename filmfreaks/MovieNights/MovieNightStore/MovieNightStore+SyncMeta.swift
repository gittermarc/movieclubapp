//
//  MovieNightStore+SyncMeta.swift
//  filmfreaks
//
//  Split from MovieNightStore+CloudFlush.swift (MOVIENIGHT-STORE-RESPONSIBILITY-SPLIT-1)
//

import Foundation

extension MovieNightStore {

    // MARK: - Sync meta

    func beginSync() {
        syncCount += 1
        if syncCount == 1 {
            isSyncing = true
        }
    }

    func endSync() {
        syncCount = max(0, syncCount - 1)
        if syncCount == 0 {
            isSyncing = false
        }
    }

    func applyPendingCount(_ count: Int, forGroupId groupId: String) {
        pendingCloudChangesByGroup[groupId] = count
        defaults.set(count, forKey: syncMetaKey(groupId, "pending"))
    }

    func markCloudSyncSuccess(forGroupId groupId: String) {
        lastCloudSyncAtByGroup[groupId] = .now
        lastCloudSyncErrorByGroup.removeValue(forKey: groupId)

        defaults.set(Date(), forKey: syncMetaKey(groupId, "lastAt"))
        defaults.removeObject(forKey: syncMetaKey(groupId, "lastError"))
    }

    func markCloudSyncFailure(_ error: Error, forGroupId groupId: String) {
        let msg = error is MovieNightPlanningError ? error.localizedDescription : String(describing: error)
        lastCloudSyncErrorByGroup[groupId] = msg
        if error is MovieNightPlanningError, activeContext?.groupId == groupId {
            for record in planningRecords where record.groupID == groupId && record.cloudPending {
                planningIssuesByEvent[MovieNightEventQueueKey(groupId: record.groupID, eventId: record.eventID)] = msg
            }
        }
        defaults.set(msg, forKey: syncMetaKey(groupId, "lastError"))
    }

    func ensureSyncMetaLoaded(forGroupId groupId: String) {
        // Only load once per group. Pending count can legitimately be 0.
        if pendingCloudChangesByGroup.keys.contains(groupId) {
            return
        }

        let pending = defaults.integer(forKey: syncMetaKey(groupId, "pending"))
        pendingCloudChangesByGroup[groupId] = pending

        if let lastAt = defaults.object(forKey: syncMetaKey(groupId, "lastAt")) as? Date {
            lastCloudSyncAtByGroup[groupId] = lastAt
        }

        if let err = defaults.string(forKey: syncMetaKey(groupId, "lastError")), !err.isEmpty {
            lastCloudSyncErrorByGroup[groupId] = err
        }
    }

    func syncMetaKey(_ groupId: String, _ suffix: String) -> String {
        GroupScopedStorage.UserDefaultsKey.movieNightSyncMeta(groupId: groupId, suffix: suffix)
    }
}
