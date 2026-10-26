import Foundation

nonisolated enum MovieNightCompletionMerge {
    /// Missing means an older producer has no knowledge of the field. Two
    /// different present payloads are a conflict, never a last-writer-wins merge.
    static func preserving(_ stored: MovieNightEvent, in incoming: MovieNightEvent) throws -> MovieNightEvent {
        guard stored.id == incoming.id, stored.groupId == incoming.groupId else {
            throw MovieNightCompletionError.invalidPayload
        }
        guard let existing = stored.completionPayload else { return incoming }
        if let proposed = incoming.completionPayload,
           !existing.isSame(as: proposed, eventID: stored.id, groupID: stored.groupId) {
            throw MovieNightCompletionError.conflict
        }
        var result = incoming
        result.completionPayload = existing
        return result
    }
}
