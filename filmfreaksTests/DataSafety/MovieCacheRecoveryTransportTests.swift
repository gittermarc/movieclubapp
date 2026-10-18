import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieCacheRecoveryTransportTests {
    @Test func fullReadIgnoresExistingTokenAndStagesMoviesAndRatingsTogether() async throws {
        let suite = try TestUserDefaultsSuite()
        let context = makeContext()
        let oldMovie = Data("old-movie-token".utf8)
        let oldRating = Data("old-rating-token".utf8)
        let next = Data("staged-new-token".utf8)
        let keys = tokenKeys(context)
        suite.defaults.set(oldMovie, forKey: keys[0])
        suite.defaults.set(oldRating, forKey: keys[1])
        let movie = Movie(title: "Synthetischer Cloud-Film", year: "2001")
        let reviewer = UUID()
        let rating = Rating(reviewerId: reviewer, reviewerName: "Testperson", scores: [.action: 3])
        let reader = RecoveryReaderFake()
        reader.zoneRead = MovieCacheRecoveryZoneRead(
            records: [try movieRecord(movie, groupId: context.id), try ratingRecord(rating, movieId: movie.id, groupId: context.id)],
            checkpointData: next
        )
        let loader = MovieCacheRecoveryLoader(reader: reader, defaults: suite.defaults, contextLookup: { _ in context })

        let snapshot = try await loader.fetchFullSnapshot(forGroupId: context.id)

        #expect(snapshot.entries.map(\.movie.id) == [movie.id])
        #expect(snapshot.ratings.ratingsByMovieId[movie.id]?.first?.reviewerId == reviewer)
        #expect(snapshot.ratings.isFullSnapshot)
        #expect(reader.zoneContexts == [contextWithEmptyName(context)])
        #expect(suite.defaults.data(forKey: keys[0]) == oldMovie)
        #expect(suite.defaults.data(forKey: keys[1]) == oldRating)
        try loader.validateRecoverySnapshot(snapshot, forGroupId: context.id)
        try loader.commitRecoverySnapshot(snapshot, forGroupId: context.id)
        #expect(suite.defaults.data(forKey: keys[0]) == next)
        #expect(suite.defaults.data(forKey: keys[1]) == next)
    }

    @Test func failedZoneReadKeepsBothOriginalTokens() async throws {
        let suite = try TestUserDefaultsSuite()
        let context = makeContext()
        let keys = tokenKeys(context)
        let original = Data("original".utf8)
        keys.forEach { suite.defaults.set(original, forKey: $0) }
        let reader = RecoveryReaderFake()
        reader.zoneError = RecoveryFailure.page
        let loader = MovieCacheRecoveryLoader(reader: reader, defaults: suite.defaults, contextLookup: { _ in context })

        await #expect(throws: RecoveryFailure.self) { try await loader.fetchFullSnapshot(forGroupId: context.id) }

        #expect(keys.allSatisfy { suite.defaults.data(forKey: $0) == original })
    }

    @Test func payloadTimestampSurvivesMissingIndexedTimestampAndNewestDuplicateWins() async throws {
        let suite = try TestUserDefaultsSuite()
        let context = makeContext()
        let movie = Movie(title: "Zeitstempel-Fixture", year: "2002")
        let reviewer = UUID()
        var older = Rating(reviewerId: reviewer, reviewerName: "Fixture", scores: [.action: 1])
        older.updatedAt = Date(timeIntervalSince1970: 100)
        var newer = Rating(reviewerId: reviewer, reviewerName: "Fixture", scores: [.action: 3])
        newer.updatedAt = Date(timeIntervalSince1970: 200)
        let reader = RecoveryReaderFake()
        reader.zoneRead = MovieCacheRecoveryZoneRead(
            records: [try movieRecord(movie, groupId: context.id),
                      try ratingRecord(older, movieId: movie.id, groupId: context.id),
                      try ratingRecord(newer, movieId: movie.id, groupId: context.id)],
            checkpointData: Data("complete".utf8)
        )
        let loader = MovieCacheRecoveryLoader(reader: reader, defaults: suite.defaults, contextLookup: { _ in context })

        let snapshot = try await loader.fetchFullSnapshot(forGroupId: context.id)

        #expect(snapshot.ratings.ratingsByMovieId[movie.id] == [newer])
    }

    @Test func allCheckpointNamespacesAreValidatedBeforeAnyCommitWrite() async throws {
        let suite = try TestUserDefaultsSuite()
        let context = makeContext(scope: .shared)
        let keys = tokenKeys(context)
        let original = Data("old".utf8)
        let changed = Data("intervening-rating-checkpoint".utf8)
        keys.forEach { suite.defaults.set(original, forKey: $0) }
        let reader = RecoveryReaderFake()
        reader.zoneRead = MovieCacheRecoveryZoneRead(records: [], checkpointData: Data("new".utf8))
        let loader = MovieCacheRecoveryLoader(reader: reader, defaults: suite.defaults, contextLookup: { _ in context })
        let snapshot = try await loader.fetchFullSnapshot(forGroupId: context.id)
        suite.defaults.set(changed, forKey: keys[1])

        #expect(throws: MovieCacheRecoveryError.self) { try loader.commitRecoverySnapshot(snapshot, forGroupId: context.id) }

        #expect(suite.defaults.data(forKey: keys[0]) == original)
        #expect(suite.defaults.data(forKey: keys[1]) == changed)
    }

    @Test func changedRouteDiscardsReadWithoutCheckpointWrite() async throws {
        let suite = try TestUserDefaultsSuite()
        let original = makeContext()
        var selectedContext = original
        let keys = tokenKeys(original)
        let old = Data("old".utf8)
        keys.forEach { suite.defaults.set(old, forKey: $0) }
        let reader = RecoveryReaderFake()
        reader.zoneRead = MovieCacheRecoveryZoneRead(records: [], checkpointData: Data("new".utf8))
        reader.onZoneRead = { selectedContext.scope = .shared }
        let loader = MovieCacheRecoveryLoader(reader: reader, defaults: suite.defaults, contextLookup: { _ in selectedContext })

        await #expect(throws: MovieCacheRecoveryError.self) { try await loader.fetchFullSnapshot(forGroupId: original.id) }

        #expect(keys.allSatisfy { suite.defaults.data(forKey: $0) == old })
    }

    @Test func malformedMovieMakesWholeFullReadFail() async throws {
        let suite = try TestUserDefaultsSuite()
        let context = makeContext()
        let reader = RecoveryReaderFake()
        reader.zoneRead = MovieCacheRecoveryZoneRead(records: [CKRecord(recordType: "Movie")], checkpointData: Data("new".utf8))
        let loader = MovieCacheRecoveryLoader(reader: reader, defaults: suite.defaults, contextLookup: { _ in context })

        await #expect(throws: MovieCacheRecoveryError.self) { try await loader.fetchFullSnapshot(forGroupId: context.id) }

        #expect(tokenKeys(context).allSatisfy { suite.defaults.data(forKey: $0) == nil })
    }

    @Test func emptyCompleteZoneReadIsAuthoritative() async throws {
        let suite = try TestUserDefaultsSuite()
        let context = makeContext()
        let reader = RecoveryReaderFake()
        reader.zoneRead = MovieCacheRecoveryZoneRead(records: [], checkpointData: Data("empty-complete".utf8))
        let loader = MovieCacheRecoveryLoader(reader: reader, defaults: suite.defaults, contextLookup: { _ in context })

        let snapshot = try await loader.fetchFullSnapshot(forGroupId: context.id)

        #expect(snapshot.entries.isEmpty)
        #expect(snapshot.ratings.ratingsByMovieId.isEmpty)
        #expect(snapshot.ratings.isFullSnapshot)
        #expect(snapshot.checkpoint?.tokenUpdates.count == 2)
    }

    @Test func historicalZoneMovieWithoutGroupFieldsUsesCapturedZoneContext() async throws {
        let suite = try TestUserDefaultsSuite()
        let context = makeContext()
        let movie = Movie(title: "Historischer Zonenfilm", year: "1997")
        let reader = RecoveryReaderFake()
        reader.zoneRead = MovieCacheRecoveryZoneRead(
            records: [try movieRecord(movie, groupId: nil)], checkpointData: Data("complete".utf8)
        )
        let loader = MovieCacheRecoveryLoader(reader: reader, defaults: suite.defaults, contextLookup: { _ in context })

        let snapshot = try await loader.fetchFullSnapshot(forGroupId: context.id)

        #expect(snapshot.entries.first?.movie.id == movie.id)
        #expect(snapshot.entries.first?.movie.groupId == context.id)
    }

    @Test func legacyReadIncludesPayloadOnlyMoviesWithoutMigrationAndRequiresRatings() async throws {
        let suite = try TestUserDefaultsSuite()
        let reader = RecoveryReaderFake()
        let modern = Movie(title: "Modern", year: "2001")
        var legacy = Movie(title: "Legacy", year: "1999")
        legacy.groupId = "synthetic-legacy-group"
        let legacyRecord = try movieRecord(legacy, groupId: nil)
        reader.movieRecords = [try movieRecord(modern, groupId: legacy.groupId), legacyRecord]
        let loader = MovieCacheRecoveryLoader(reader: reader, defaults: suite.defaults, contextLookup: { _ in nil })

        let snapshot = try await loader.fetchFullSnapshot(forGroupId: legacy.groupId)

        #expect(Set(snapshot.entries.map(\.movie.id)) == Set([modern.id, legacy.id]))
        #expect(snapshot.checkpoint?.tokenUpdates.isEmpty == true)
        #expect(reader.legacyRatingReadCount == 1)
        reader.ratingError = RecoveryFailure.ratings
        await #expect(throws: RecoveryFailure.self) { try await loader.fetchFullSnapshot(forGroupId: legacy.groupId) }
    }

    @Test func pageFailureNeverReturnsPartialResultOrCheckpoint() async throws {
        var cursors: [Int?] = []
        var didReturn = false

        await #expect(throws: RecoveryFailure.self) {
            let result = try await MovieCacheRecoveryReadPager.collect { (cursor: Int?) -> MovieCacheRecoveryReadPage<Int, Int> in
                cursors.append(cursor)
                if cursor == nil { return MovieCacheRecoveryReadPage(values: [1], nextCursor: 1, checkpointData: Data("partial".utf8)) }
                throw RecoveryFailure.page
            }
            didReturn = true
            #expect(result.values.isEmpty)
        }

        #expect(cursors.count == 2)
        #expect(didReturn == false)
    }

    @Test func pagerCollectsEveryPageAndOnlyFinalCheckpoint() async throws {
        let result = try await MovieCacheRecoveryReadPager.collect { (cursor: Int?) -> MovieCacheRecoveryReadPage<Int, Int> in
            if cursor == nil { return MovieCacheRecoveryReadPage(values: [1], nextCursor: 1, checkpointData: Data("partial".utf8)) }
            return MovieCacheRecoveryReadPage(values: [2], nextCursor: nil, checkpointData: Data("complete".utf8))
        }

        #expect(result.values == [1, 2])
        #expect(result.checkpointData == Data("complete".utf8))
    }

    private func makeContext(scope: GroupScope = .private) -> GroupContext {
        let id = UUID().uuidString
        return GroupContext(id: id, name: "Fixture", scope: scope, zoneName: "group.\(id)", ownerName: "fixture-owner")
    }

    private func contextWithEmptyName(_ context: GroupContext) -> GroupContext {
        var copy = context
        copy.name = ""
        return copy
    }

    private func tokenKeys(_ context: GroupContext) -> [String] {
        let zone = CKRecordZone.ID(zoneName: context.zoneName, ownerName: context.ownerName)
        let scope: CloudKitZoneChangeTokenStore.Scope = context.scope == .shared ? .shared : .private
        return ["movies", "ratings"].map { CloudKitZoneChangeTokenStore.tokenKey(namespace: $0, scope: scope, zoneID: zone) }
    }

    private func movieRecord(_ movie: Movie, groupId: String?) throws -> CKRecord {
        let record = CKRecord(recordType: "Movie", recordID: CKRecord.ID(recordName: movie.id.uuidString))
        record["payload"] = try JSONEncoder().encode(movie) as CKRecordValue
        record["groupId"] = groupId.map { $0 as CKRecordValue }
        return record
    }

    private func ratingRecord(_ rating: Rating, movieId: UUID, groupId: String) throws -> CKRecord {
        let record = CKRecord(recordType: "MovieRating")
        record["payload"] = try JSONEncoder().encode(rating) as CKRecordValue
        record["movieId"] = movieId.uuidString as CKRecordValue
        record["groupId"] = groupId as CKRecordValue
        record["reviewerId"] = rating.reviewerId!.uuidString as CKRecordValue
        return record
    }
}

private enum RecoveryFailure: Error { case page, ratings }

@MainActor
private final class RecoveryReaderFake: MovieCacheRecoveryRecordReading {
    var zoneRead = MovieCacheRecoveryZoneRead(records: [], checkpointData: Data())
    var zoneError: (any Error)?
    var ratingError: (any Error)?
    var movieRecords: [CKRecord] = []
    var ratingRecords: [CKRecord] = []
    var zoneContexts: [GroupContext] = []
    var legacyRatingReadCount = 0
    var onZoneRead: (() -> Void)?

    func fetchZoneRecords(context: GroupContext) async throws -> MovieCacheRecoveryZoneRead {
        zoneContexts.append(context)
        onZoneRead?()
        if let zoneError { throw zoneError }
        return zoneRead
    }

    func fetchLegacyMovieRecords(groupId: String?) async throws -> [CKRecord] { movieRecords }

    func fetchLegacyRatingRecords(groupId: String?) async throws -> [CKRecord] {
        legacyRatingReadCount += 1
        if let ratingError { throw ratingError }
        return ratingRecords
    }
}
