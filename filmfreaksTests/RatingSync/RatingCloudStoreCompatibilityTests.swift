import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingCloudStoreCompatibilityTests {
    private typealias Fixture = RatingCloudTransportFixtures

    @Test func defaultAndLegacyRoutesRemainPublicAndUUIDNeedsContext() throws {
        let container = CKContainer(identifier: "iCloud.com.example.filmfreaks.tests")
        let access = CloudKitRatingRecordAccess(container: container, contextLookup: { _ in nil })
        let defaultRoute = try access.route(groupId: nil)
        let legacyRoute = try access.route(groupId: "legacy-code")
        #expect(defaultRoute.databaseScope == .public)
        #expect(defaultRoute.zoneID == nil)
        #expect(legacyRoute.databaseScope == .public)
        #expect(legacyRoute.zoneID == nil)
        #expect(throws: CloudKitRoutingError.groupContextNotReady(groupId: Fixture.groupId)) {
            try access.route(groupId: Fixture.groupId)
        }
    }

    @Test func privateGroupRoutesToItsScopeAndZone() throws {
        try assertModernRoute(scope: .private)
    }

    @Test func sharedGroupRoutesToItsScopeAndZone() throws {
        try assertModernRoute(scope: .shared)
    }

    private func assertModernRoute(scope: GroupScope) throws {
        let container = CKContainer(identifier: "iCloud.com.example.filmfreaks.tests")
        let context = GroupContext(
            id: Fixture.groupId, name: "Test", scope: scope,
            zoneName: "group-zone", ownerName: "group-owner"
        )
        let access = CloudKitRatingRecordAccess(container: container, contextLookup: { _ in context })
        let route = try access.route(groupId: Fixture.groupId)
        let expectedScope: CKDatabase.Scope = scope == .shared ? .shared : .private
        #expect(route.databaseScope == expectedScope)
        #expect(route.zoneID == CKRecordZone.ID(zoneName: "group-zone", ownerName: "group-owner"))
    }

    @Test func singleSavePreservesTimestampAndSetsGroupParent() async throws {
        let access = FakeRatingCloudRecordAccess()
        let zone = CKRecordZone.ID(zoneName: "group-zone", ownerName: "group-owner")
        access.routeValue = RatingCloudRecordRoute(databaseScope: .shared, zoneID: zone)
        let store = CloudKitRatingStore(recordAccess: access)
        let input = Fixture.rating()
        try await store.saveRating(input, movieId: Fixture.movieId, groupId: Fixture.groupId)
        let record = try #require(access.saved.first)
        let decoded = try RatingCloudRecordCodec.decode(record, reviewerId: Fixture.reviewerId)
        #expect(decoded == input)
        #expect(record.recordID.zoneID == zone)
        #expect(record.parent?.recordID == CKRecord.ID(recordName: Fixture.groupId, zoneID: zone))
    }

    @Test func batchSaveSetsParentAndPreservesEveryInputTimestamp() async throws {
        let access = FakeRatingCloudRecordAccess()
        let zone = CKRecordZone.ID(zoneName: "group-zone", ownerName: "group-owner")
        access.routeValue = RatingCloudRecordRoute(databaseScope: .private, zoneID: zone)
        let store = CloudKitRatingStore(recordAccess: access)
        var second = Fixture.rating(date: Fixture.time.addingTimeInterval(-20))
        second.reviewerId = UUID()
        try await store.saveRatingsBatch([
            (rating: Fixture.rating(), movieId: Fixture.movieId),
            (rating: second, movieId: Fixture.movieId)
        ], groupId: Fixture.groupId)
        #expect(access.saved.count == 2)
        let root = CKRecord.ID(recordName: Fixture.groupId, zoneID: zone)
        let allHaveParent = access.saved.allSatisfy { $0.parent?.recordID == root }
        #expect(allHaveParent)
        let dates = access.saved.compactMap { $0[CloudKitRatingStore.Schema.updatedAtKey] as? Date }
        #expect(dates == [Fixture.time, Fixture.time.addingTimeInterval(-20)])
    }

    @Test func identicalPayloadWithMissingParentIsRepairedBySingleSave() async throws {
        let access = FakeRatingCloudRecordAccess()
        let zone = CKRecordZone.ID(zoneName: "group-zone", ownerName: "group-owner")
        access.routeValue = RatingCloudRecordRoute(databaseScope: .shared, zoneID: zone)
        let input = Fixture.rating()
        let existing = try Fixture.record(rating: input, groupId: Fixture.groupId, route: access.routeValue)
        existing.parent = nil
        access.records[existing.recordID] = existing
        try await CloudKitRatingStore(recordAccess: access).saveRating(
            input, movieId: Fixture.movieId, groupId: Fixture.groupId
        )
        #expect(access.saved.count == 1)
        let saved = try #require(access.saved.first)
        #expect(saved.parent?.recordID == CKRecord.ID(recordName: Fixture.groupId, zoneID: zone))
        let decoded = try RatingCloudRecordCodec.decode(saved, reviewerId: Fixture.reviewerId)
        #expect(decoded == input)
    }

    @Test func identicalPayloadWithWrongParentIsRepairedByBatchSave() async throws {
        let access = FakeRatingCloudRecordAccess()
        let zone = CKRecordZone.ID(zoneName: "group-zone", ownerName: "group-owner")
        access.routeValue = RatingCloudRecordRoute(databaseScope: .private, zoneID: zone)
        let input = Fixture.rating()
        let existing = try Fixture.record(rating: input, groupId: Fixture.groupId, route: access.routeValue)
        existing.parent = CKRecord.Reference(recordID: CKRecord.ID(recordName: "wrong-root", zoneID: zone), action: .none)
        access.records[existing.recordID] = existing
        try await CloudKitRatingStore(recordAccess: access).saveRatingsBatch(
            [(rating: input, movieId: Fixture.movieId)], groupId: Fixture.groupId
        )
        #expect(access.saved.count == 1)
        let saved = try #require(access.saved.first)
        #expect(saved.parent?.recordID == CKRecord.ID(recordName: Fixture.groupId, zoneID: zone))
        let decoded = try RatingCloudRecordCodec.decode(saved, reviewerId: Fixture.reviewerId)
        #expect(decoded == input)
    }

    @Test func batchReportsSuccessfulAndFailedItemsAndContinues() async throws {
        let access = FakeRatingCloudRecordAccess()
        access.saveFailureForReviewer = Fixture.reviewerId
        let store = CloudKitRatingStore(recordAccess: access)
        var second = Fixture.rating()
        let secondReviewer = UUID()
        second.reviewerId = secondReviewer
        do {
            try await store.saveRatingsBatch([
                (rating: Fixture.rating(), movieId: Fixture.movieId),
                (rating: second, movieId: Fixture.movieId)
            ], groupId: nil)
            Issue.record("A failed batch item must not report overall success")
        } catch let error as RatingCloudBatchError {
            #expect(error.succeededIndices == [1])
            #expect(error.failures.count == 1)
            #expect(error.failures.first?.index == 0)
            #expect(error.failures.first?.reviewerId == Fixture.reviewerId)
        }
        #expect(access.saved.count == 2)
    }

    @Test func legacyIdentityWithoutGroupIsDeterministicAndUsesExistingIDEncoding() {
        let rating = Rating(reviewerName: " Marc ", scores: [:])
        let first = RatingCloudRecordCodec.reviewerId(for: rating, groupId: nil)
        let second = RatingCloudRecordCodec.reviewerId(for: rating, groupId: "  ")
        let expected = StableID.deterministicUUID(forName: "Marc", groupId: "__default__")
        #expect(first == second)
        #expect(first == expected)
        let id = RatingCloudRecordCodec.recordID(groupId: nil, movieId: Fixture.movieId, reviewerId: first)
        let raw = "nogroup|" + Fixture.movieId.uuidString + "|" + first.uuidString.lowercased()
        let expectedName = Data(raw.utf8).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        #expect(id.recordName == expectedName)
    }

    @Test func absentTimestampIsPreparedOnceAndRemainsStableAcrossTransportRetries() async throws {
        let access = FakeRatingCloudRecordAccess()
        let mutation = try Fixture.upsert(Fixture.rating(date: nil))
        let prepared = try #require(mutation.rating)
        #expect(prepared.updatedAt == Fixture.time)
        let transport = CloudKitRatingTransport(access: access)
        _ = try await transport.send(mutation)
        _ = try await transport.send(mutation)
        #expect(access.saved.count == 1)
        let saved = try #require(access.saved.first)
        let date = saved[CloudKitRatingStore.Schema.updatedAtKey] as? Date
        #expect(date == Fixture.time)
    }

    @Test func recordTimestampOverridesPayloadTimestampAndPayloadBackfillsAbsentField() throws {
        let record = try Fixture.record(rating: Fixture.rating())
        let fieldDate = Fixture.time.addingTimeInterval(5)
        record[CloudKitRatingStore.Schema.updatedAtKey] = fieldDate as CKRecordValue
        let fieldResult = try RatingCloudRecordCodec.decode(record, reviewerId: Fixture.reviewerId)
        #expect(fieldResult.updatedAt == fieldDate)
        record[CloudKitRatingStore.Schema.updatedAtKey] = nil
        let payloadResult = try RatingCloudRecordCodec.decode(record, reviewerId: Fixture.reviewerId)
        #expect(payloadResult.updatedAt == Fixture.time)
    }

    @Test func defaultRouteDoesNotInventGroupParent() async throws {
        let access = FakeRatingCloudRecordAccess()
        _ = try await CloudKitRatingTransport(access: access).send(Fixture.upsert())
        let record = try #require(access.saved.first)
        #expect(record.parent == nil)
        #expect(record[CloudKitRatingStore.Schema.groupIdKey] == nil)
    }

    @Test func convenienceDeleteIsIdempotentAndUsesStableID() async throws {
        let access = FakeRatingCloudRecordAccess()
        let store = CloudKitRatingStore(recordAccess: access)
        try await store.deleteRating(movieId: Fixture.movieId, groupId: nil, reviewerId: Fixture.reviewerId)
        try await store.deleteRating(movieId: Fixture.movieId, groupId: nil, reviewerId: Fixture.reviewerId)
        #expect(access.fetchCount == 2)
        #expect(access.deleted.isEmpty)
    }
}
