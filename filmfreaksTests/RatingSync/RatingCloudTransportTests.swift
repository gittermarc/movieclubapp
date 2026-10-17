import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingCloudTransportTests {
    private typealias Fixture = RatingCloudTransportFixtures

    @Test func missingRecordCreatesStableMovieRatingWithOriginalTimestamp() async throws {
        let access = FakeRatingCloudRecordAccess()
        let mutation = try Fixture.upsert()
        let result = try await CloudKitRatingTransport(access: access).send(mutation)
        let saved = try #require(access.saved.first)
        let decoded = try RatingCloudRecordCodec.decode(saved, reviewerId: Fixture.reviewerId)
        #expect(saved.recordType == "MovieRating")
        #expect(decoded == mutation.rating)
        #expect(decoded.updatedAt == Fixture.time)
        #expect(result == .applied(serverRating: decoded))
        let expectedID = RatingCloudRecordCodec.recordID(
            groupId: nil, movieId: Fixture.movieId, reviewerId: Fixture.reviewerId
        )
        #expect(saved.recordID == expectedID)
    }

    @Test func repeatedUpsertAfterLostResponseIsAlreadyAppliedWithoutAnotherWrite() async throws {
        let access = FakeRatingCloudRecordAccess()
        let mutation = try Fixture.upsert()
        let transport = CloudKitRatingTransport(access: access)
        _ = try await transport.send(mutation)
        let result = try await transport.send(mutation)
        #expect(access.saved.count == 1)
        #expect(result == .applied(serverRating: mutation.rating))
    }

    @Test func networkFetchFailureDoesNotCreateReplacementRecord() async throws {
        let access = FakeRatingCloudRecordAccess()
        access.fetchError = CKError(.networkFailure)
        do {
            _ = try await CloudKitRatingTransport(access: access).send(Fixture.upsert())
            Issue.record("A failed fetch must not become a new record")
        } catch let error as CKError {
            #expect(error.code == .networkFailure)
        }
        #expect(access.saved.isEmpty)
    }

    @Test func permissionFetchFailureDoesNotCreateReplacementRecord() async throws {
        let access = FakeRatingCloudRecordAccess()
        access.fetchError = CKError(.permissionFailure)
        do {
            _ = try await CloudKitRatingTransport(access: access).send(Fixture.upsert())
            Issue.record("Permission errors must propagate")
        } catch let error as CKError {
            #expect(error.code == .permissionFailure)
        }
        #expect(access.saved.isEmpty)
    }

    @Test func newerServerWinsAndReturnsItsPayloadWithoutWrite() async throws {
        let access = FakeRatingCloudRecordAccess()
        let server = Fixture.rating(date: Fixture.time.addingTimeInterval(1), comment: "Remote")
        let record = try Fixture.record(rating: server)
        access.records[record.recordID] = record
        let result = try await CloudKitRatingTransport(access: access).send(Fixture.upsert())
        #expect(result == .conflict(serverRating: server))
        #expect(access.saved.isEmpty)
    }

    @Test func equalTimestampWithDifferentPayloadIsUnresolvedConflict() async throws {
        let access = FakeRatingCloudRecordAccess()
        let server = Fixture.rating(comment: "Simultaneous edit")
        let record = try Fixture.record(rating: server)
        access.records[record.recordID] = record
        let result = try await CloudKitRatingTransport(access: access).send(Fixture.upsert())
        #expect(result == .conflict(serverRating: server))
        #expect(access.saved.isEmpty)
    }

    @Test func unknownServerTimestampIsPreservedAsConflict() async throws {
        let access = FakeRatingCloudRecordAccess()
        let server = Fixture.rating(date: nil, comment: "Legacy remote")
        let record = try Fixture.record(rating: server)
        access.records[record.recordID] = record
        let result = try await CloudKitRatingTransport(access: access).send(Fixture.upsert())
        #expect(result == .conflict(serverRating: server))
        #expect(access.saved.isEmpty)
    }

    @Test func olderServerCanBeUpdatedWithOriginalLocalTimestamp() async throws {
        let access = FakeRatingCloudRecordAccess()
        let server = Fixture.rating(date: Fixture.time.addingTimeInterval(-1))
        let record = try Fixture.record(rating: server)
        access.records[record.recordID] = record
        let mutation = try Fixture.upsert()
        let result = try await CloudKitRatingTransport(access: access).send(mutation)
        #expect(access.saved.count == 1)
        #expect(result == .applied(serverRating: mutation.rating))
    }

    @Test func racingSaveReturnsServerConflictWithoutBlindRetry() async throws {
        let access = FakeRatingCloudRecordAccess()
        let server = Fixture.rating(date: Fixture.time.addingTimeInterval(1), comment: "Racing edit")
        let record = try Fixture.record(rating: server)
        access.saveError = CKError(.serverRecordChanged, userInfo: [CKRecordChangedErrorServerRecordKey: record])
        let result = try await CloudKitRatingTransport(access: access).send(Fixture.upsert())
        #expect(result == .conflict(serverRating: server))
        #expect(access.saved.count == 1)
    }

    @Test func malformedServerPayloadNeverGetsOverwritten() async throws {
        let access = FakeRatingCloudRecordAccess()
        let record = try Fixture.record(rating: Fixture.rating())
        record[CloudKitRatingStore.Schema.payloadKey] = Data("broken".utf8) as CKRecordValue
        access.records[record.recordID] = record
        do {
            _ = try await CloudKitRatingTransport(access: access).send(Fixture.upsert())
            Issue.record("Malformed server data must remain unresolved")
        } catch let error as RatingCloudTransportError {
            #expect(error == .malformedServerPayload)
        }
        #expect(access.saved.isEmpty)
    }

    @Test func repeatedDeleteOfMissingRecordSucceeds() async throws {
        let access = FakeRatingCloudRecordAccess()
        let transport = CloudKitRatingTransport(access: access)
        let result = try await transport.send(Fixture.deletion())
        let retry = try await transport.send(Fixture.deletion())
        #expect(result == .deleted)
        #expect(retry == .deleted)
        #expect(access.deleted.isEmpty)
    }

    @Test func recordDisappearingAfterDeletePreflightIsSuccess() async throws {
        let access = FakeRatingCloudRecordAccess()
        let record = try Fixture.record(rating: Fixture.rating())
        access.records[record.recordID] = record
        access.deleteError = CKError(.unknownItem)
        let result = try await CloudKitRatingTransport(access: access).send(Fixture.deletion())
        #expect(result == .deleted)
        #expect(access.deleted.count == 1)
    }

    @Test func newerServerBlocksStaleDelete() async throws {
        let access = FakeRatingCloudRecordAccess()
        let server = Fixture.rating(date: Fixture.time.addingTimeInterval(1))
        let record = try Fixture.record(rating: server)
        access.records[record.recordID] = record
        let result = try await CloudKitRatingTransport(access: access).send(Fixture.deletion())
        #expect(result == .conflict(serverRating: server))
        #expect(access.deleted.isEmpty)
    }

    @Test func unknownTimestampBlocksDelete() async throws {
        let access = FakeRatingCloudRecordAccess()
        let server = Fixture.rating(date: nil)
        let record = try Fixture.record(rating: server)
        access.records[record.recordID] = record
        let result = try await CloudKitRatingTransport(access: access).send(Fixture.deletion())
        #expect(result == .conflict(serverRating: server))
        #expect(access.deleted.isEmpty)
    }

    @Test func missingGroupContextStopsBeforeAnyRecordRequest() async throws {
        let access = FakeRatingCloudRecordAccess()
        access.routeError = CloudKitRoutingError.groupContextNotReady(groupId: Fixture.groupId)
        do {
            _ = try await CloudKitRatingTransport(access: access).send(Fixture.upsert(groupId: Fixture.groupId))
            Issue.record("Missing context must stop routing")
        } catch let error as CloudKitRoutingError {
            #expect(error == .groupContextNotReady(groupId: Fixture.groupId))
        }
        #expect(access.fetchCount == 0)
        #expect(access.saved.isEmpty)
    }

    @Test func partialRecordErrorIsUnwrappedForRetryPolicy() async throws {
        let access = FakeRatingCloudRecordAccess()
        let mutation = try Fixture.upsert()
        let recordID = RatingCloudRecordCodec.recordID(
            groupId: nil, movieId: Fixture.movieId, reviewerId: Fixture.reviewerId
        )
        let item = CKError(.networkFailure)
        access.saveError = CKError(.partialFailure, userInfo: [CKPartialErrorsByItemIDKey: [recordID: item]])
        do {
            _ = try await CloudKitRatingTransport(access: access).send(mutation)
            Issue.record("An item failure must propagate")
        } catch let error as CKError {
            #expect(error.code == .networkFailure)
        }
    }

    @Test func uuidGroupCannotFallBackToPublicEvenWithCustomRecordAccess() async throws {
        let access = FakeRatingCloudRecordAccess()
        do {
            _ = try await CloudKitRatingTransport(access: access).send(Fixture.upsert(groupId: Fixture.groupId))
            Issue.record("A modern group must never reach Public DB")
        } catch let error as CloudKitRoutingError {
            #expect(error == .groupContextNotReady(groupId: Fixture.groupId))
        }
        #expect(access.fetchCount == 0)
    }

    @Test func privateRouteWithoutGroupFailsBeforeAnyRecordAccess() async throws {
        let access = FakeRatingCloudRecordAccess()
        access.routeValue = RatingCloudRecordRoute(
            databaseScope: .private, zoneID: CKRecordZone.ID(zoneName: "zone", ownerName: "owner")
        )
        do {
            _ = try await CloudKitRatingTransport(access: access).send(Fixture.upsert())
            Issue.record("A private rating needs a group root")
        } catch let error as RatingCloudTransportError {
            #expect(error == .invalidRoute)
        }
        #expect(access.fetchCount == 0)
    }

    @Test func equalPayloadFromRacingSaveWithMissingParentRemainsUnresolved() async throws {
        let access = FakeRatingCloudRecordAccess()
        access.routeValue = RatingCloudRecordRoute(
            databaseScope: .shared, zoneID: CKRecordZone.ID(zoneName: "zone", ownerName: "owner")
        )
        let mutation = try Fixture.upsert(groupId: Fixture.groupId)
        let rating = try #require(mutation.rating)
        let server = try Fixture.record(rating: rating, groupId: Fixture.groupId, route: access.routeValue)
        server.parent = nil
        access.saveError = CKError(.serverRecordChanged, userInfo: [CKRecordChangedErrorServerRecordKey: server])
        let result = try await CloudKitRatingTransport(access: access).send(mutation)
        #expect(result == .conflict(serverRating: rating))
        #expect(access.saved.count == 1)
    }
}
