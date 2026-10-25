import Foundation

/// The transport identity includes the complete group and original member.
/// Length-independent base64url components cannot alias another group's IDs.
nonisolated struct MovieNightPollQueueKey: Hashable, Sendable {
    let groupID: String
    let recordType: MovieNightCloudDirtyJournalRecordType
    let recordID: String

    init(record: MovieNightPollRecord) throws {
        groupID = record.groupID
        if let ballot = record.ballot {
            recordType = .pollBallot
            recordID = Self.ballotRecordID(groupID: ballot.groupId, pollID: ballot.pollID, memberID: ballot.memberID)
        } else if let poll = record.poll {
            recordType = .poll
            recordID = Self.pollRecordID(groupID: poll.groupId, pollID: poll.id)
        } else { throw MovieNightPollError.unreadable }
    }

    static func pollRecordID(groupID: String, pollID: UUID) -> String {
        MovieNightPollIdentity.pollRecordName(groupID: groupID, pollID: pollID)
    }

    static func ballotRecordID(groupID: String, pollID: UUID, memberID: UUID) -> String {
        MovieNightPollIdentity.ballotRecordName(groupID: groupID, pollID: pollID, memberID: memberID)
    }
}
