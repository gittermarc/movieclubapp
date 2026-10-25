import CloudKit
import Foundation
@testable import filmfreaks

@MainActor
final class PollCloudRecordAccess: MovieNightEventRecordAccess {
    var records: [CKRecord.ID: CKRecord] = [:]
    var revisions: [CKRecord.ID: Int] = [:]
    var beforeSave: (@MainActor (CKRecord.ID) async throws -> Void)?
    var afterFetch: (@MainActor (CKRecord.ID) -> Void)?
    private(set) var saveCount = 0

    func fetch(_ id: CKRecord.ID) async throws -> MovieNightCloudEventRecord? {
        let value = records[id].map { MovieNightCloudEventRecord(record: clone($0), version: String(revisions[id] ?? 0)) }
        let action = afterFetch
        afterFetch = nil
        action?(id)
        return value
    }

    func save(_ record: CKRecord, expectedVersion: String?) async throws {
        let action = beforeSave
        beforeSave = nil
        try await action?(record.recordID)
        let current = records[record.recordID].map { _ in String(revisions[record.recordID] ?? 0) }
        guard expectedVersion == current else { throw MovieNightCompletionError.recordVersionChanged }
        records[record.recordID] = clone(record)
        revisions[record.recordID, default: 0] += 1
        saveCount += 1
    }

    func install(_ poll: MovieNightPoll) throws {
        let id = CKRecord.ID(recordName: MovieNightPollIdentity.pollRecordName(groupID: poll.groupId, pollID: poll.id))
        let record = CKRecord(recordType: "MovieNightPoll", recordID: id)
        try MovieNightPollRecordCodec.apply(poll, to: record)
        records[id] = record
        revisions[id, default: 0] += 1
    }

    func ballot(_ poll: MovieNightPoll, member: UUID) throws -> MovieNightPollBallot? {
        let name = MovieNightPollIdentity.ballotRecordName(groupID: poll.groupId, pollID: poll.id, memberID: member)
        return try records[CKRecord.ID(recordName: name)].map { try MovieNightPollRecordCodec.ballot($0, groupID: poll.groupId) }
    }

    private func clone(_ record: CKRecord) -> CKRecord {
        let copy = CKRecord(recordType: record.recordType, recordID: record.recordID)
        for key in record.allKeys() { copy[key] = record[key] }
        copy.parent = record.parent
        return copy
    }
}

@MainActor
enum PollCloudTestData {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)

    static func poll(group: String = "cloud-poll", id: UUID = UUID(), creator: UUID = UUID()) throws -> MovieNightPoll {
        let revision = UUID()
        let content = MovieNightDatePollContent(contentRevision: UUID(), planningTimeZoneID: "Europe/Berlin",
            options: [.init(utcMinute: 30_000_060), .init(utcMinute: 30_000_120)])
        return MovieNightPoll(id: id, groupId: group, creatorID: creator, title: "Filmabend",
            note: nil, createdAt: now, updatedAt: now, payload: try .init(content),
            statusPayload: try .init(MovieNightPollStatusContent(status: .open)),
            resultEventID: UUID(), revision: revision)
    }

    static func ballot(_ poll: MovieNightPoll, member: UUID, decisions: [MovieNightPollDecision]) throws -> MovieNightPollBallot {
        let content = try poll.dateContent()
        let answers = zip(content.options, decisions).map { MovieNightPollAnswer(optionID: $0.0.id, decision: $0.1) }
        return MovieNightPollBallot(groupId: poll.groupId, pollID: poll.id, memberID: member,
            revision: UUID(), updatedAt: now, payload: try .init(MovieNightDatePollBallotContent(
                contentRevision: content.contentRevision, answers: answers)))
    }

    static func create(_ poll: MovieNightPoll) -> MovieNightPollRecord {
        receipt(.init(id: poll.revision, mutation: .create(poll)), actor: poll.creatorID, poll: poll)
    }

    static func update(_ baseline: MovieNightPoll, _ replacement: MovieNightPoll) -> MovieNightPollRecord {
        receipt(.init(id: replacement.revision, mutation: .update(baseline: baseline, replacement: replacement)),
            actor: baseline.creatorID, poll: replacement)
    }

    static func vote(_ poll: MovieNightPoll, baseline: MovieNightPollBallot? = nil,
                     replacement: MovieNightPollBallot) -> MovieNightPollRecord {
        receipt(.init(id: replacement.revision, mutation: .ballot(poll: poll, baseline: baseline, replacement: replacement)),
            actor: replacement.memberID, ballot: replacement)
    }

    private static func receipt(_ command: MovieNightPollCommand, actor: UUID,
                                poll: MovieNightPoll? = nil, ballot: MovieNightPollBallot? = nil) -> MovieNightPollRecord {
        MovieNightPollRecord(command: command, actorID: actor, activationID: UUID(), profileActivationID: UUID(),
            poll: poll, ballot: ballot, cloudPending: true)
    }
}
