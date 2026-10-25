import CloudKit
import Foundation

/// The versioned complete envelope is distinct from queryable identity columns.
/// Nested unknown payloads and unknown envelope keys survive its Codable boundary.
@MainActor
enum MovieNightPollRecordCodec {
    static let payloadKey = "payload"

    static func poll(_ record: CKRecord, groupID: String) throws -> MovieNightPoll {
        guard record.recordType == "MovieNightPoll", record["groupId"] as? String == groupID,
              let raw = record[payloadKey] as? String else { throw MovieNightPollError.unreadable }
        let poll = try MovieNightPollCanonical.decode(MovieNightPoll.self, from: Data(raw.utf8))
        guard poll.groupId == groupID,
              record["pollId"] as? String == poll.id.uuidString.lowercased(),
              record["creatorId"] as? String == poll.creatorID.uuidString.lowercased(),
              record["revision"] as? String == poll.revision.uuidString.lowercased(),
              record.recordID.recordName == MovieNightPollIdentity.pollRecordName(groupID: groupID, pollID: poll.id)
        else { throw MovieNightPollError.unreadable }
        return poll
    }

    static func ballot(_ record: CKRecord, groupID: String) throws -> MovieNightPollBallot {
        guard record.recordType == "MovieNightPollBallot", record["groupId"] as? String == groupID,
              let raw = record[payloadKey] as? String else { throw MovieNightPollError.unreadable }
        let ballot = try MovieNightPollCanonical.decode(MovieNightPollBallot.self, from: Data(raw.utf8))
        guard ballot.groupId == groupID,
              record["pollId"] as? String == ballot.pollID.uuidString.lowercased(),
              record["memberId"] as? String == ballot.memberID.uuidString.lowercased(),
              record["revision"] as? String == ballot.revision.uuidString.lowercased(),
              record.recordID.recordName == MovieNightPollIdentity.ballotRecordName(groupID: groupID,
                  pollID: ballot.pollID, memberID: ballot.memberID)
        else { throw MovieNightPollError.unreadable }
        return ballot
    }

    static func apply(_ poll: MovieNightPoll, to record: CKRecord) throws {
        record["groupId"] = poll.groupId as CKRecordValue
        record["pollId"] = poll.id.uuidString.lowercased() as CKRecordValue
        record["creatorId"] = poll.creatorID.uuidString.lowercased() as CKRecordValue
        record["revision"] = poll.revision.uuidString.lowercased() as CKRecordValue
        record["createdAt"] = poll.createdAt as CKRecordValue
        record["updatedAt"] = poll.updatedAt as CKRecordValue
        record[payloadKey] = String(decoding: try MovieNightPollCanonical.data(poll), as: UTF8.self) as CKRecordValue
    }

    static func apply(_ ballot: MovieNightPollBallot, to record: CKRecord) throws {
        record["groupId"] = ballot.groupId as CKRecordValue
        record["pollId"] = ballot.pollID.uuidString.lowercased() as CKRecordValue
        record["memberId"] = ballot.memberID.uuidString.lowercased() as CKRecordValue
        record["revision"] = ballot.revision.uuidString.lowercased() as CKRecordValue
        record["updatedAt"] = ballot.updatedAt as CKRecordValue
        record[payloadKey] = String(decoding: try MovieNightPollCanonical.data(ballot), as: UTF8.self) as CKRecordValue
    }
}
