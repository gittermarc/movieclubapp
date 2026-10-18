import CloudKit
import Foundation

/// Pages stay request-local, including continuation tokens. No UserDefaults access.
struct MovieCacheRecoveryReadPage<Cursor, Value> {
    let values: [Value]
    let nextCursor: Cursor?
    let checkpointData: Data?
}

@MainActor
enum MovieCacheRecoveryReadPager {
    static func collect<Cursor, Value>(
        fetchPage: (Cursor?) async throws -> MovieCacheRecoveryReadPage<Cursor, Value>
    ) async throws -> (values: [Value], checkpointData: Data?) {
        var cursor: Cursor?
        var values: [Value] = []
        var checkpointData: Data?
        repeat {
            try Task.checkCancellation()
            let page = try await fetchPage(cursor)
            try Task.checkCancellation()
            values.append(contentsOf: page.values)
            cursor = page.nextCursor
            checkpointData = page.checkpointData
        } while cursor != nil
        return (values, checkpointData)
    }
}

nonisolated enum MovieCacheRecoveryRecordMutation {
    case changed(CKRecord)
    case deleted(CKRecord.ID)
}

@MainActor
final class CloudKitMovieCacheRecoveryReader: MovieCacheRecoveryRecordReading {
    private let movieStore: CloudKitMovieStore
    private let ratingStore: CloudKitRatingStore?

    init(movieStore: CloudKitMovieStore, ratingStore: CloudKitRatingStore?) {
        self.movieStore = movieStore
        self.ratingStore = ratingStore
    }

    func fetchZoneRecords(context: GroupContext) async throws -> MovieCacheRecoveryZoneRead {
        guard DataSafetyRuntime.allowsLiveServices else { throw DataSafetyIsolationError.liveServiceDisabled }
        guard let ratingStore,
              movieStore.container.containerIdentifier == ratingStore.container.containerIdentifier else {
            throw MovieCacheRecoveryError.ratingsUnavailable
        }
        let database = context.scope == .shared
            ? movieStore.container.sharedCloudDatabase : movieStore.container.privateCloudDatabase
        let zone = CKRecordZone.ID(zoneName: context.zoneName, ownerName: context.ownerName)
        let result = try await MovieCacheRecoveryReadPager.collect { (cursor: CKServerChangeToken?) in
            try await Self.zonePage(database: database, zone: zone, previousToken: cursor)
        }
        guard let checkpointData = result.checkpointData else { throw MovieCacheRecoveryError.missingCheckpoint }
        var records: [CKRecord.ID: CKRecord] = [:]
        for change in result.values {
            switch change {
            case .changed(let record): records[record.recordID] = record
            case .deleted(let id): records.removeValue(forKey: id)
            }
        }
        return MovieCacheRecoveryZoneRead(records: Array(records.values), checkpointData: checkpointData)
    }

    func fetchLegacyMovieRecords(groupId: String?) async throws -> [CKRecord] {
        guard DataSafetyRuntime.allowsLiveServices else { throw DataSafetyIsolationError.liveServiceDisabled }
        let database = movieStore.container.publicCloudDatabase
        var records: [CKRecord] = []
        if let groupId {
            records = try await queryAll(
                database: database, recordType: "Movie", predicate: NSPredicate(format: "%K == %@", "groupId", groupId)
            )
        }
        // Always include old payload-only records, even if modern indexed records exist.
        // The normal fetch method migrates these records on the server, so it is excluded.
        records += try await queryWithoutGroup(database: database, recordType: "Movie")
        return uniqueRecords(records)
    }

    func fetchLegacyRatingRecords(groupId: String?) async throws -> [CKRecord] {
        guard DataSafetyRuntime.allowsLiveServices else { throw DataSafetyIsolationError.liveServiceDisabled }
        guard let ratingStore else { throw MovieCacheRecoveryError.ratingsUnavailable }
        guard let groupId else {
            return try await queryWithoutGroup(
                database: ratingStore.container.publicCloudDatabase, recordType: CloudKitRatingStore.Schema.recordType
            )
        }
        let predicate = NSPredicate(format: "%K == %@", "groupId", groupId)
        return try await queryAll(
            database: ratingStore.container.publicCloudDatabase,
            recordType: CloudKitRatingStore.Schema.recordType, predicate: predicate
        )
    }

    private func queryAll(database: CKDatabase, recordType: String, predicate: NSPredicate) async throws -> [CKRecord] {
        let query = CKQuery(recordType: recordType, predicate: predicate)
        let result = try await MovieCacheRecoveryReadPager.collect { (cursor: CKQueryOperation.Cursor?) in
            try await Self.queryPage(database: database, query: query, cursor: cursor)
        }
        return result.values
    }

    private func queryWithoutGroup(database: CKDatabase, recordType: String) async throws -> [CKRecord] {
        // CloudKit does not support every compound NULL/empty predicate shape.
        // Keep both supported legacy representations as independent full queries.
        let missing = try await queryAll(
            database: database, recordType: recordType, predicate: NSPredicate(format: "%K == NULL", "groupId")
        )
        let empty = try await queryAll(
            database: database, recordType: recordType, predicate: NSPredicate(format: "%K == %@", "groupId", "")
        )
        return uniqueRecords(missing + empty)
    }

    private func uniqueRecords(_ records: [CKRecord]) -> [CKRecord] {
        Array(Dictionary(records.map { ($0.recordID, $0) }, uniquingKeysWith: { _, last in last }).values)
    }

    private static func queryPage(
        database: CKDatabase, query: CKQuery, cursor: CKQueryOperation.Cursor?
    ) async throws -> MovieCacheRecoveryReadPage<CKQueryOperation.Cursor, CKRecord> {
        let raw: (records: [CKRecord], cursor: CKQueryOperation.Cursor?) = try await withCheckedThrowingContinuation { continuation in
            let operation: CKQueryOperation
            if let cursor { operation = CKQueryOperation(cursor: cursor) }
            else { operation = CKQueryOperation(query: query) }
            let accumulator = CloudKitQueryPageAccumulator<CKRecord>()
            operation.recordMatchedBlock = { _, result in accumulator.append(result) }
            operation.queryResultBlock = { result in
                switch result {
                case .failure(let error): continuation.resume(throwing: error)
                case .success(let nextCursor):
                    do { continuation.resume(returning: (try accumulator.snapshot(), nextCursor)) }
                    catch { continuation.resume(throwing: error) }
                }
            }
            database.add(operation)
        }
        return MovieCacheRecoveryReadPage(values: raw.records, nextCursor: raw.cursor, checkpointData: nil)
    }

    private static func zonePage(
        database: CKDatabase, zone: CKRecordZone.ID, previousToken: CKServerChangeToken?
    ) async throws -> MovieCacheRecoveryReadPage<CKServerChangeToken, MovieCacheRecoveryRecordMutation> {
        let raw: CloudKitRecoveryZonePageAccumulator.Value = try await withCheckedThrowingContinuation { continuation in
            let config = CKFetchRecordZoneChangesOperation.ZoneConfiguration()
            config.previousServerChangeToken = previousToken
            let operation = CKFetchRecordZoneChangesOperation(
                recordZoneIDs: [zone], configurationsByRecordZoneID: [zone: config]
            )
            operation.fetchAllChanges = false
            let accumulator = CloudKitRecoveryZonePageAccumulator()
            operation.recordWasChangedBlock = { _, result in accumulator.append(result) }
            operation.recordWithIDWasDeletedBlock = { id, _ in accumulator.delete(id) }
            operation.recordZoneFetchResultBlock = { id, result in
                guard id == zone else { return }
                switch result {
                case .success(let info): accumulator.finish(token: info.serverChangeToken, moreComing: info.moreComing)
                case .failure(let error): accumulator.fail(error)
                }
            }
            operation.fetchRecordZoneChangesResultBlock = { result in
                switch result {
                case .failure(let error): continuation.resume(throwing: error)
                case .success:
                    do { continuation.resume(returning: try accumulator.snapshot()) }
                    catch { continuation.resume(throwing: error) }
                }
            }
            database.add(operation)
        }
        guard let token = raw.token else { throw MovieCacheRecoveryError.missingCheckpoint }
        let data = try NSKeyedArchiver.archivedData(withRootObject: token, requiringSecureCoding: true)
        return MovieCacheRecoveryReadPage(
            values: raw.mutations, nextCursor: raw.moreComing ? token : nil, checkpointData: data
        )
    }
}

/// CloudKit invokes callbacks off the MainActor. Preserve record/delete order and
/// fail the entire page if a single record or the zone callback fails.
nonisolated private final class CloudKitRecoveryZonePageAccumulator: @unchecked Sendable {
    nonisolated struct Value {
        let mutations: [MovieCacheRecoveryRecordMutation]
        let token: CKServerChangeToken?
        let moreComing: Bool
    }

    private let lock = NSLock()
    private var mutations: [MovieCacheRecoveryRecordMutation] = []
    private var token: CKServerChangeToken?
    private var moreComing = false
    private var firstError: (any Error)?

    func append(_ result: Result<CKRecord, any Error>) {
        lock.lock()
        defer { lock.unlock() }
        switch result {
        case .success(let record): mutations.append(.changed(record))
        case .failure(let error): if firstError == nil { firstError = error }
        }
    }

    func delete(_ id: CKRecord.ID) {
        lock.lock()
        defer { lock.unlock() }
        mutations.append(.deleted(id))
    }

    func finish(token: CKServerChangeToken, moreComing: Bool) {
        lock.lock()
        defer { lock.unlock() }
        self.token = token
        self.moreComing = moreComing
    }

    func fail(_ error: any Error) {
        lock.lock()
        defer { lock.unlock() }
        if firstError == nil { firstError = error }
    }

    func snapshot() throws -> Value {
        lock.lock()
        defer { lock.unlock() }
        if let firstError { throw firstError }
        return Value(mutations: mutations, token: token, moreComing: moreComing)
    }
}
