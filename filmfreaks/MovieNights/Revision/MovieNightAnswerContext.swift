import Foundation

/// Bind the answer's content too: changedKeys uploads from old clients leave
/// unknown fields on CloudKit records intact. A retained new context must not
/// authorize an old client's subsequently overwritten decision/timestamp.
nonisolated struct MovieNightAnswerContext: Codable, Hashable, Sendable {
    let schemaVersion: Int
    let operationID: UUID
    let term: MovieNightTermIdentity
    let userID: UUID
    let decision: MovieNightResponse.Decision
    let responseMilliseconds: Int64

    init(operationID: UUID, term: MovieNightTermIdentity, userID: UUID,
         decision: MovieNightResponse.Decision, respondedAt: Date) throws {
        schemaVersion = 1
        self.operationID = operationID
        self.term = term
        self.userID = userID
        self.decision = decision
        responseMilliseconds = try MovieNightTermIdentity.milliseconds(respondedAt)
    }

    static let keys: Set<String> = ["schemaVersion", "operationID", "term", "userID", "decision", "responseMilliseconds"]
}
