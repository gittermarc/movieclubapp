import CloudKit
import Foundation

/// Uses complete queries, independent of the already advanced movieNights token.
/// No marker or zone token is changed here. The domain owner acknowledges only
/// after successful context-gated durable adoption of both record types.
@MainActor
struct MovieNightPollBackfillReader {
    let readRecords: @MainActor (String, String) async throws -> [CKRecord]

    func read(groupID: String) async throws -> MovieNightPollCloudBatch {
        var batch = MovieNightPollCloudBatch(isFullSnapshot: true)
        let polls = try await readRecords("MovieNightPoll", groupID)
        try Task.checkCancellation()
        let ballots = try await readRecords("MovieNightPollBallot", groupID)
        try Task.checkCancellation()
        var seen: Set<CKRecord.ID> = []
        for record in polls + ballots {
            guard seen.insert(record.recordID).inserted else {
                throw MovieNightPollCloudProblem(kind: .incomplete,
                    message: "Die Cloudabfrage enthält widersprüchliche doppelte Abstimmungsrecords. Bitte erneut laden.")
            }
            try Self.append(record, groupID: groupID, to: &batch)
        }
        return batch
    }

    static func append(_ record: CKRecord, groupID: String,
                       to batch: inout MovieNightPollCloudBatch) throws {
        do {
            switch record.recordType {
            case "MovieNightPoll": batch.polls.append(try MovieNightPollRecordCodec.poll(record, groupID: groupID))
            case "MovieNightPollBallot": batch.ballots.append(try MovieNightPollRecordCodec.ballot(record, groupID: groupID))
            default: throw MovieNightPollError.unreadable
            }
        } catch {
            let archive = try NSKeyedArchiver.archivedData(withRootObject: record, requiringSecureCoding: true)
            batch.opaqueRecords.append(.init(recordType: record.recordType,
                recordName: record.recordID.recordName, groupID: groupID,
                archive: archive, message: error.localizedDescription))
        }
    }
}
