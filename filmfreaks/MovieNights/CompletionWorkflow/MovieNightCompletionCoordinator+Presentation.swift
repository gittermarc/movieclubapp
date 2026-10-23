import Foundation

extension MovieNightCompletionCoordinator {
    /// Strict, read-only presentation access. Views never decode or write the
    /// workflow journal and cannot turn a reference snapshot into a source.
    func presentationIntent(eventID: UUID, context: MovieRatingWriteContext) throws -> MovieNightCompletionIntent? {
        guard movies.ratingWriteContext == context, nights.activeContext == context,
              let groupID = context.groupId else { throw MovieNightCompletionWorkflowError.unavailable }
        return try journal.entries()[MovieNightCompletion.storageKey(eventID: eventID, groupID: groupID)]
    }
}
