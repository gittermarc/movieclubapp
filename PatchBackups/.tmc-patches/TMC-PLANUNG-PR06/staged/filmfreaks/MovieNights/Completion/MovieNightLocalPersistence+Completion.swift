import Foundation

extension MovieNightLocalPersistence {
    func loadConfirmed() throws -> Snapshot {
        guard let data = try fileAccess.read(fileURL) else { return .empty() }
        return try decoder.decode(Snapshot.self, from: data)
    }

    /// All ordinary snapshots use this same actor turn and preserve every
    /// already stored completion, even when the incoming snapshot predates it.
    func commitSnapshot(_ snapshot: Snapshot) throws {
        try writeVerified(mergedSnapshot(snapshot))
    }

    func mergedSnapshot(_ snapshot: Snapshot) throws -> Snapshot {
        let stored = try loadConfirmed()
        var copy = snapshot
        for (group, events) in stored.eventsByGroup {
            for event in events where event.completionPayload != nil {
                var list = copy.eventsByGroup[group] ?? []
                if let index = list.firstIndex(where: { $0.id == event.id }) {
                    list[index] = try MovieNightCompletionMerge.preserving(event, in: list[index])
                } else {
                    list.append(event)
                }
                copy.eventsByGroup[group] = list
            }
        }
        // Only acknowledgeCompletion can remove an existing recovery seed.
        copy.pendingCompletionIDs = stored.pendingCompletionIDs
        try preservePlanning(stored: stored, incoming: &copy)
        try preservePolls(stored: stored, incoming: &copy)
        try preserveFinalizations(stored: stored, incoming: &copy)
        return copy
    }

    func commitCompletion(_ completion: MovieNightCompletion, expectedEvent: MovieNightEvent,
                          permit: MovieNightCompletionPermit) throws -> MovieNightEvent {
        try permit.whileValid {
            try completion.validate(eventID: expectedEvent.id, groupID: expectedEvent.groupId)
            var snapshot = try loadConfirmed()
            guard var events = snapshot.eventsByGroup[completion.groupID],
                  let index = events.firstIndex(where: { $0.id == completion.eventID }) else {
                throw MovieNightCompletionError.eventMissing
            }
            var event = events[index]
            if let existing = event.completionPayload {
                let value = try existing.value(eventID: event.id, groupID: event.groupId)
                guard value == completion else { throw MovieNightCompletionError.conflict }
                return event // A previous verified commit is the authority, not save().
            }
            // Compare exactly the representation normal snapshot persistence
            // writes, including Foundation Date's Unix/reference-date rounding.
            let canonicalExpected = try decoder.decode(MovieNightEvent.self, from: encoder.encode(expectedEvent))
            guard event == canonicalExpected else { throw MovieNightCompletionError.superseded }
            event.completionPayload = try MovieNightCompletionPayload(completion)
            event.updatedAt = max(event.updatedAt, completion.completedAt)
            events[index] = event
            snapshot.eventsByGroup[completion.groupID] = events
            snapshot.pendingCompletionIDs[completion.storageKey] = completion.completionID
            try writeVerified(snapshot)
            return event
        }
    }

    func acknowledgeCompletion(eventID: UUID, groupID: String, completionID: UUID) throws {
        var snapshot = try loadConfirmed()
        let key = MovieNightCompletion.storageKey(eventID: eventID, groupID: groupID)
        guard snapshot.pendingCompletionIDs[key] == completionID else { return }
        snapshot.pendingCompletionIDs.removeValue(forKey: key)
        try writeVerified(snapshot)
    }

    func writeVerified(_ snapshot: Snapshot) throws {
        var copy = snapshot
        copy.schemaVersion = 5
        copy.savedAt = .now
        let data = try encoder.encode(copy)
        try fileAccess.write(data, fileURL)
        guard try fileAccess.read(fileURL) == data else {
            throw MovieNightCompletionError.persistenceVerification
        }
    }
}
