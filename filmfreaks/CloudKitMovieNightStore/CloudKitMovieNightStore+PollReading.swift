import CloudKit
import Foundation

extension CloudKitMovieNightStore {
    func fetchMovieNightPollBackfill(forGroupId groupId: String) async throws -> MovieNightPollCloudBatch {
        let route = try routedDatabase(forGroupId: groupId)
        let reader = MovieNightPollBackfillReader { recordType, groupID in
            let query = CKQuery(recordType: recordType, predicate: NSPredicate(format: "%K == %@", groupIdKey, groupID))
            return try await queryAllRecords(database: route.db, query: query, zoneID: route.zoneID)
        }
        return try await reader.read(groupID: groupId)
    }

    func appendPollRecord(_ record: CKRecord, groupID: String,
                          to batch: inout MovieNightPollCloudBatch) throws {
        try MovieNightPollBackfillReader.append(record, groupID: groupID, to: &batch)
    }

    func pollCloudProblem(_ error: Error) -> MovieNightPollCloudProblem {
        if let problem = error as? MovieNightPollCloudProblem { return problem }
        let kind: MovieNightPollCloudProblem.Kind
        if error is CancellationError { kind = .invalidContext }
        else if let error = error as? CKError, error.code == .unknownItem || error.code == .invalidArguments {
            kind = .unavailable
        } else { kind = .incomplete }
        return .init(kind: kind, message: error.localizedDescription)
    }
}
