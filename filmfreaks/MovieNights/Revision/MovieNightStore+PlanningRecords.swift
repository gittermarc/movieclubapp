import Foundation

extension MovieNightStore {
    /// Actor receipts can resume on MainActor after later housekeeping. Neither
    /// an older receipt nor recovery snapshot can undo an ACK or known tombstone.
    func adoptPlanningRecords(_ incoming: [MovieNightPlanningRecord]) {
        let known = Dictionary(planningRecords.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        let ids = Set(incoming.map(\.id))
        var merged = incoming.map { record in
            guard let previous = known[record.id] else { return record }
            guard previous.command == record.command else {
                planningIssuesByEvent[MovieNightEventQueueKey(groupId: record.groupID, eventId: record.eventID)] = MovieNightPlanningError.unreadable.localizedDescription
                return previous
            }
            var result = record
            result.cloudPending = record.cloudPending && previous.cloudPending
            if previous.sourceRemoved == true { result.sourceRemoved = true }
            return result
        }
        merged.append(contentsOf: planningRecords.filter { !ids.contains($0.id) })
        planningRecords = merged
    }
}
