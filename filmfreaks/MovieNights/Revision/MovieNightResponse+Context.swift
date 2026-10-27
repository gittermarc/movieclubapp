import Foundation

nonisolated extension MovieNightResponse {
    /// A known stale binding can be explicitly answered again. Opaque future or
    /// damaged data cannot be silently replaced by a supported-version answer.
    func answerContextIssue(groupID: String) -> String? {
        guard let answerContextPayload else { return nil }
        do {
            let value = try answerContextPayload.decode(MovieNightAnswerContext.self, keys: MovieNightAnswerContext.keys)
            try value.term.validate(groupID: groupID, eventID: eventId)
            guard value.schemaVersion == 1, value.userID == userId else { throw MovieNightPlanningError.unreadable }
            return nil
        } catch { return MovieNightPlanningError.unreadable.localizedDescription }
    }
}
