import CloudKit
import Foundation
@testable import filmfreaks

@MainActor
final class FakeRatingCloudRecordAccess: RatingCloudRecordAccess {
    var routeValue = RatingCloudRecordRoute(databaseScope: .public, zoneID: nil)
    var routeError: (any Error)?
    var fetchError: (any Error)?
    var saveError: (any Error)?
    var deleteError: (any Error)?
    var records: [CKRecord.ID: CKRecord] = [:]
    var saved: [CKRecord] = []
    var deleted: [CKRecord.ID] = []
    var routedGroups: [String?] = []
    var fetchCount = 0
    var saveFailureForReviewer: UUID?

    func route(groupId: String?) throws -> RatingCloudRecordRoute {
        routedGroups.append(groupId)
        if let routeError { throw routeError }
        return routeValue
    }

    func fetch(_ id: CKRecord.ID, route: RatingCloudRecordRoute) async throws -> CKRecord {
        fetchCount += 1
        if let fetchError { throw fetchError }
        guard let record = records[id] else { throw CKError(.unknownItem) }
        return record
    }

    func save(_ record: CKRecord, route: RatingCloudRecordRoute) async throws -> CKRecord {
        saved.append(record)
        if let saveFailureForReviewer,
           record[CloudKitRatingStore.Schema.reviewerIdKey] as? String == saveFailureForReviewer.uuidString.lowercased() {
            throw CKError(.permissionFailure)
        }
        if let saveError { throw saveError }
        records[record.recordID] = record
        return record
    }

    func delete(_ id: CKRecord.ID, route: RatingCloudRecordRoute) async throws {
        deleted.append(id)
        if let deleteError { throw deleteError }
        records.removeValue(forKey: id)
    }
}

@MainActor
enum RatingCloudTransportFixtures {
    static let time = Date(timeIntervalSince1970: 10_000)
    static let movieId = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
    static let reviewerId = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
    static let groupId = "33333333-3333-3333-3333-333333333333"

    static func rating(date: Date? = Date(timeIntervalSince1970: 10_000), comment: String = "Test") -> Rating {
        Rating(reviewerId: reviewerId, reviewerName: "Marc", scores: [.action: 3], comment: comment, updatedAt: date)
    }

    static func upsert(_ rating: Rating? = nil, groupId: String? = nil) throws -> RatingCloudMutation {
        try RatingMutationFactory.makeUpsert(
            rating: rating ?? Self.rating(), movieId: movieId, groupId: groupId, now: time
        )
    }

    static func deletion(groupId: String? = nil) -> RatingCloudMutation {
        RatingMutationFactory.makeDelete(movieId: movieId, groupId: groupId, reviewerId: reviewerId, now: time)
    }

    static func record(
        rating: Rating, groupId: String? = nil, route: RatingCloudRecordRoute? = nil
    ) throws -> CKRecord {
        let route = route ?? RatingCloudRecordRoute(databaseScope: .public, zoneID: nil)
        let key = RatingMutationKey(groupId: groupId, movieId: movieId, reviewerId: reviewerId)
        let baseID = RatingCloudRecordCodec.recordID(groupId: groupId, movieId: movieId, reviewerId: reviewerId)
        let id = route.zoneID.map { CKRecord.ID(recordName: baseID.recordName, zoneID: $0) } ?? baseID
        let record = CKRecord(recordType: CloudKitRatingStore.Schema.recordType, recordID: id)
        try RatingCloudRecordCodec.apply(rating, key: key, record: record, route: route)
        return record
    }
}
