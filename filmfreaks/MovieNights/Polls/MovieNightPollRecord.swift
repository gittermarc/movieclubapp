import Foundation

/// A confirmed acceptance/recovery receipt in the existing movie-night file.
/// The existing dirty journal remains the sole transport queue.
nonisolated struct MovieNightPollRecord: Codable, Equatable, Sendable {
    var schemaVersion = 1
    let command: MovieNightPollCommand
    let actorID: UUID
    let activationID: UUID
    let profileActivationID: UUID
    let poll: MovieNightPoll?
    let ballot: MovieNightPollBallot?
    var cloudPending: Bool
    var sourceRemoved: Bool? = nil

    var id: UUID { command.id }
    var groupID: String { command.groupID }
    var pollID: UUID { command.pollID }

    func validate() throws {
        guard schemaVersion == 1 else { throw MovieNightPollError.unreadable }
        let expected: MovieNightPollChange
        switch command.mutation {
        case .create:
            expected = try command.apply(currentPoll: nil, currentBallot: nil,
                                         actorID: actorID, now: command.requestedAt)
        case .update(let baseline, _):
            expected = try command.apply(currentPoll: baseline, currentBallot: nil,
                                         actorID: actorID, now: command.requestedAt)
        case .ballot(let target, let baseline, _):
            expected = try command.apply(currentPoll: target, currentBallot: baseline,
                                         actorID: actorID, now: command.requestedAt)
        }
        guard expected.poll == poll, expected.ballot == ballot,
              poll != nil || ballot != nil else { throw MovieNightPollError.unreadable }
    }
}
