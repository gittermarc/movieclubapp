import CloudKit
import Foundation

enum RatingCloudRecordCodec {
    static func reviewerId(for rating: Rating, groupId: String?) -> UUID {
        rating.reviewerId ?? StableID.deterministicUUID(
            forName: rating.reviewerName,
            groupId: CloudKitRouting.normalizedGroupId(groupId) ?? "__default__"
        )
    }

    static func recordID(groupId: String?, movieId: UUID, reviewerId: UUID) -> CKRecord.ID {
        let gid = CloudKitRouting.normalizedGroupId(groupId) ?? "nogroup"
        let raw = gid + "|" + movieId.uuidString + "|" + reviewerId.uuidString.lowercased()
        let encoded = Data(raw.utf8).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        return CKRecord.ID(recordName: encoded)
    }

    static func decode(_ record: CKRecord, reviewerId: UUID) throws -> Rating {
        guard let data = record[CloudKitRatingStore.Schema.payloadKey] as? Data,
              var value = try? JSONDecoder().decode(Rating.self, from: data)
        else { throw RatingCloudTransportError.malformedServerPayload }
        let fieldID = (record[CloudKitRatingStore.Schema.reviewerIdKey] as? String).flatMap(UUID.init(uuidString:))
        if let fieldID, fieldID != reviewerId {
            throw RatingCloudTransportError.malformedServerPayload
        }
        value.reviewerId = value.reviewerId ?? fieldID ?? reviewerId
        guard value.reviewerId == reviewerId else {
            throw RatingCloudTransportError.malformedServerPayload
        }
        value.updatedAt = (record[CloudKitRatingStore.Schema.updatedAtKey] as? Date)
            ?? value.updatedAt ?? record.modificationDate
        return value
    }

    static func apply(
        _ rating: Rating, key: RatingMutationKey, record: CKRecord, route: RatingCloudRecordRoute
    ) throws {
        record[CloudKitRatingStore.Schema.payloadKey] = try JSONEncoder().encode(rating) as CKRecordValue
        record[CloudKitRatingStore.Schema.movieIdKey] = key.movieId.uuidString as CKRecordValue
        record[CloudKitRatingStore.Schema.groupIdKey] = key.groupId.map { $0 as CKRecordValue }
        record[CloudKitRatingStore.Schema.reviewerIdKey] = key.reviewerId.uuidString.lowercased() as CKRecordValue
        record[CloudKitRatingStore.Schema.reviewerNameKey] = rating.reviewerName as CKRecordValue
        record[CloudKitRatingStore.Schema.updatedAtKey] = rating.updatedAt.map { $0 as CKRecordValue }
        if let gid = key.groupId, let zoneID = route.zoneID {
            let root = CKRecord.ID(recordName: gid, zoneID: zoneID)
            record.parent = CKRecord.Reference(recordID: root, action: .none)
        } else {
            record.parent = nil
        }
    }

    static func parentMatches(
        _ record: CKRecord, key: RatingMutationKey, route: RatingCloudRecordRoute
    ) -> Bool {
        if let groupId = key.groupId, let zoneID = route.zoneID {
            return record.parent?.recordID == CKRecord.ID(recordName: groupId, zoneID: zoneID)
        }
        return record.parent == nil
    }
}
