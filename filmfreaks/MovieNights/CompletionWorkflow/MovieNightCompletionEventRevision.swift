import Foundation

nonisolated enum MovieNightCompletionEventRevision {
    static func matches(_ lhs: MovieNightEvent, _ rhs: MovieNightEvent) throws -> Bool {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(lhs) == encoder.encode(rhs)
    }

    static func validate(_ event: MovieNightEvent?, intent: MovieNightCompletionIntent, now: Date) throws {
        guard let event, event.id == intent.completion.eventID, event.groupId == intent.completion.groupID else {
            throw MovieNightCompletionWorkflowError.eventChanged
        }
        if event.completionPayload != nil {
            guard event.completion == intent.completion else { throw MovieNightCompletionWorkflowError.eventChanged }
            return
        }
        guard event.status != .cancelled else { throw MovieNightCompletionWorkflowError.cancelled }
        guard event.proposedStart <= now else { throw MovieNightCompletionWorkflowError.notStarted }
        guard try matches(event, intent.expectedEvent) else { throw MovieNightCompletionWorkflowError.eventChanged }
    }
}
