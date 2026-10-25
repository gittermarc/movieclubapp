import Foundation

nonisolated enum MovieNightCompletionMerge {
    /// Missing means an older producer has no knowledge of the field. Keep the
    /// latest complete ordinary revision, preferring stored fields on a tie.
    /// Different present payloads conflict even when the incoming event is older.
    static func preserving(_ stored: MovieNightEvent, in incoming: MovieNightEvent) throws -> MovieNightEvent {
        guard stored.id == incoming.id, stored.groupId == incoming.groupId else {
            throw MovieNightCompletionError.invalidPayload
        }
        guard let existing = stored.completionPayload else {
            return MovieNightSchedulingMerge.preserving(stored, in: incoming)
        }
        if let proposed = incoming.completionPayload,
           !existing.isSame(as: proposed, eventID: stored.id, groupID: stored.groupId) {
            throw MovieNightCompletionError.conflict
        }
        var result = stored.updatedAt >= incoming.updatedAt ? stored : incoming
        result.completionPayload = existing
        return MovieNightSchedulingMerge.preserving(stored, in: result)
    }
}
