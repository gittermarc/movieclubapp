import Foundation
@testable import filmfreaks

@MainActor
enum PollPersistenceTestSupport {
    static func reserving(_ eventID: UUID, in poll: MovieNightPoll) -> MovieNightPoll {
        MovieNightPoll(schemaVersion: poll.schemaVersion, id: poll.id, groupId: poll.groupId,
            creatorID: poll.creatorID, title: poll.title, note: poll.note, createdAt: poll.createdAt,
            updatedAt: poll.updatedAt, payload: poll.payload, statusPayload: poll.statusPayload,
            resultEventID: eventID, revision: poll.revision)
    }

    static func ballot(_ values: [MovieNightPollBallot], memberID: UUID) -> MovieNightPollBallot? {
        for value in values where value.memberID == memberID { return value }
        return nil
    }

    static func record(_ values: [MovieNightPollRecord], groupID: String, operationID: UUID? = nil) -> MovieNightPollRecord? {
        for value in values where value.groupID == groupID {
            if operationID == nil || value.id == operationID { return value }
        }
        return nil
    }

    static func commit(_ record: MovieNightPollRecord, to persistence: MovieNightLocalPersistence,
                       permit: MovieNightCompletionPermit = MovieNightCompletionPermit()) async throws -> MovieNightLocalPersistence.PollReceipt {
        try await persistence.commitPoll(record.command, actorID: record.actorID,
            activationID: record.activationID, profileActivationID: record.profileActivationID,
            cloudPending: record.cloudPending, permit: permit, now: PollSyncTestSupport.now)
    }
}
