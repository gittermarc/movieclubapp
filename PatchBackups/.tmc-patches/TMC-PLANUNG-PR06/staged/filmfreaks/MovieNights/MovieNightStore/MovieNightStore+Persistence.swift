//
//  MovieNightStore+Persistence.swift
//  filmfreaks
//
//  Split from MovieNightStore.swift (P0.3)
//

import Foundation

extension MovieNightStore {

    // MARK: - Debug / Utilities

    func purgeAllLocalData() {
        eventsByGroup.removeAll()
        responsesByGroup.removeAll()
        activityByGroup.removeAll()
        presetsByGroup.removeAll()

        // Replacing with an empty snapshot also preserves serialization with earlier writes.
        persist()
    }

    // MARK: - Persistence

    func persist() {
        let snapshot = MovieNightLocalPersistence.Snapshot(
            schemaVersion: 5,
            savedAt: .now,
            eventsByGroup: eventsByGroup,
            responsesByGroup: responsesByGroup,
            activityByGroup: activityByGroup,
            presetsByGroup: presetsByGroup,
            planningRecords: planningRecords,
            pollsByGroup: pollsByGroup,
            pollBallotsByGroup: pollBallotsByGroup,
            pollRecords: pollRecords,
            pollBackfillVersions: pollBackfillVersions,
            pollIssues: pollStoredIssues,
            pollCloudOpaqueRecords: pollCloudOpaqueRecords,
            pollRemovedKeys: pollRemovedKeys,
            pollBallotRemovedKeys: pollBallotRemovedKeys,
            pollFinalizations: pollFinalizations
        )

        let previous = persistenceTask
        let context = activeContext
        let revision = activationRevision
        persistenceTask = Task { @MainActor in
            await previous?.value
            do {
                try await persistence.commitSnapshot(snapshot)
                guard activeContext == context, activationRevision == revision else { return }
                localPersistenceError = nil
            } catch {
                guard activeContext == context, activationRevision == revision else { return }
                localPersistenceError = error.localizedDescription
            }
        }
    }

    /// Fixtures await both initial reads and queued snapshots before deleting their root.
    func flushPendingPersistence() async {
        await initialLoadTask?.value
        await persistenceTask?.value
    }

    func appendActivity(_ event: MovieNightActivityEvent, groupId: String) {
        var list = activityByGroup[groupId] ?? []
        list.append(event)
        // Keep a cap so the JSON doesn't grow forever in P2.
        if list.count > 200 {
            list = Array(list.suffix(200))
        }
        activityByGroup[groupId] = list
    }
}
