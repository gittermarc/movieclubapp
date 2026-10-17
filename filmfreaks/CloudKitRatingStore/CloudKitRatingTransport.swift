import CloudKit
import Foundation

/// Timestamp arbitration plus change-tag guarded upserts. A retry never rewrites
/// a newer server payload, and a racing save returns the authoritative conflict.
struct CloudKitRatingTransport: RatingCloudTransport {
    let access: any RatingCloudRecordAccess

    func send(_ mutation: RatingCloudMutation) async throws -> RatingCloudOutcome {
        try mutation.validate()
        let route = try access.route(groupId: mutation.key.groupId)
        try validateRoute(route, groupId: mutation.key.groupId)
        let baseID = RatingCloudRecordCodec.recordID(
            groupId: mutation.key.groupId, movieId: mutation.key.movieId, reviewerId: mutation.key.reviewerId
        )
        let id = route.zoneID.map { CKRecord.ID(recordName: baseID.recordName, zoneID: $0) } ?? baseID
        let existing = try await fetchIfPresent(id, route: route)
        switch mutation.operation {
        case .upsert:
            return try await upsert(mutation, existing: existing, id: id, route: route)
        case .delete:
            return try await delete(mutation, existing: existing, id: id, route: route)
        }
    }

    private func validateRoute(_ route: RatingCloudRecordRoute, groupId: String?) throws {
        if let groupId, CloudKitRouting.requiresGroupContext(for: groupId),
           route.zoneID == nil || route.databaseScope == .public {
            throw CloudKitRoutingError.groupContextNotReady(groupId: groupId)
        }
        switch route.databaseScope {
        case .private, .shared:
            guard route.zoneID != nil, groupId != nil else { throw RatingCloudTransportError.invalidRoute }
        case .public:
            guard route.zoneID == nil else { throw RatingCloudTransportError.invalidRoute }
        @unknown default:
            throw RatingCloudTransportError.invalidRoute
        }
    }

    private func fetchIfPresent(_ id: CKRecord.ID, route: RatingCloudRecordRoute) async throws -> CKRecord? {
        do { return try await access.fetch(id, route: route) }
        catch {
            let itemError = RatingCloudRecordErrors.itemError(error, recordID: id)
            if RatingCloudRecordErrors.isMissing(itemError) { return nil }
            throw itemError
        }
    }

    private func upsert(
        _ mutation: RatingCloudMutation, existing: CKRecord?, id: CKRecord.ID, route: RatingCloudRecordRoute
    ) async throws -> RatingCloudOutcome {
        guard let rating = mutation.rating,
              rating.reviewerId == mutation.key.reviewerId,
              let localDate = rating.updatedAt
        else { throw RatingCloudTransportError.invalidMutation }

        if let existing {
            let server = try RatingCloudRecordCodec.decode(existing, reviewerId: mutation.key.reviewerId)
            // An already-applied retry needs no write, even after a lost response.
            if server == rating {
                if RatingCloudRecordCodec.parentMatches(existing, key: mutation.key, route: route) {
                    return .applied(serverRating: server)
                }
                // Identical legacy payloads may still need their sharing parent repaired.
            } else {
                guard let serverDate = server.updatedAt, serverDate < localDate else {
                    return .conflict(serverRating: server)
                }
            }
        }

        let record = existing ?? CKRecord(recordType: CloudKitRatingStore.Schema.recordType, recordID: id)
        try RatingCloudRecordCodec.apply(rating, key: mutation.key, record: record, route: route)
        do {
            let saved = try await access.save(record, route: route)
            guard saved.recordID == id,
                  RatingCloudRecordCodec.parentMatches(saved, key: mutation.key, route: route)
            else { throw RatingCloudTransportError.malformedServerPayload }
            return .applied(serverRating: try RatingCloudRecordCodec.decode(saved, reviewerId: mutation.key.reviewerId))
        } catch {
            let itemError = RatingCloudRecordErrors.itemError(error, recordID: id)
            guard let cloudError = itemError as? CKError,
                  cloudError.code == .serverRecordChanged
            else { throw itemError }
            let serverRecord: CKRecord
            if let provided = cloudError.userInfo[CKRecordChangedErrorServerRecordKey] as? CKRecord {
                serverRecord = provided
            } else {
                // Do not invent an outcome if the authoritative record cannot be read.
                serverRecord = try await access.fetch(id, route: route)
            }
            let server = try RatingCloudRecordCodec.decode(serverRecord, reviewerId: mutation.key.reviewerId)
            let isApplied = server == rating
                && RatingCloudRecordCodec.parentMatches(serverRecord, key: mutation.key, route: route)
            return isApplied ? .applied(serverRating: server) : .conflict(serverRating: server)
        }
    }

    private func delete(
        _ mutation: RatingCloudMutation, existing: CKRecord?, id: CKRecord.ID, route: RatingCloudRecordRoute
    ) async throws -> RatingCloudOutcome {
        guard mutation.rating == nil else { throw RatingCloudTransportError.invalidMutation }
        guard let existing else { return .deleted }
        let server = try RatingCloudRecordCodec.decode(existing, reviewerId: mutation.key.reviewerId)
        guard let serverDate = server.updatedAt, serverDate <= mutation.createdAt else {
            return .conflict(serverRating: server)
        }
        // CK deletes accept IDs, not change tags. This preflight protects against
        // already-newer data, but cannot atomically guard a simultaneous remote edit.
        do { try await access.delete(id, route: route) }
        catch {
            let itemError = RatingCloudRecordErrors.itemError(error, recordID: id)
            guard RatingCloudRecordErrors.isMissing(itemError) else { throw itemError }
        }
        return .deleted
    }
}
