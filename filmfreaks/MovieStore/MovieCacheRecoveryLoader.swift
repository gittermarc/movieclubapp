import CloudKit
import Foundation

/// The seam intentionally has no save, migration, delete or token-commit methods.
@MainActor
protocol MovieCacheRecoveryRecordReading {
    func fetchZoneRecords(context: GroupContext) async throws -> MovieCacheRecoveryZoneRead
    func fetchLegacyMovieRecords(groupId: String?) async throws -> [CKRecord]
    func fetchLegacyRatingRecords(groupId: String?) async throws -> [CKRecord]
}

struct MovieCacheRecoveryZoneRead {
    let records: [CKRecord]
    let checkpointData: Data
}

/// Makes validation and durable adoption independent of the live CloudKit stores.
@MainActor
final class MovieCacheRecoveryLoader: MovieCacheRecoveryLoading {
    private let reader: any MovieCacheRecoveryRecordReading
    private let defaults: UserDefaults
    private let contextLookup: (String) -> GroupContext?

    init(
        reader: any MovieCacheRecoveryRecordReading,
        defaults: UserDefaults = DataSafetyRuntime.defaults,
        contextLookup: ((String) -> GroupContext?)? = nil
    ) {
        self.reader = reader
        self.defaults = defaults
        self.contextLookup = contextLookup ?? { GroupContextStore.context(forGroupId: $0, defaults: defaults) }
    }

    func fetchFullSnapshot(forGroupId groupId: String?) async throws -> MovieCacheRecoverySnapshot {
        let gid = CloudKitRouting.normalizedGroupId(groupId)
        let originalRoute = try route(forGroupId: gid)
        let movieRecords: [CKRecord]
        let ratingRecords: [CKRecord]
        var tokenUpdates: [MovieCacheRecoveryTokenUpdate] = []

        switch originalRoute {
        case .zone(let id, let scope, let zoneName, let ownerName):
            let zone = CKRecordZone.ID(zoneName: zoneName, ownerName: ownerName)
            let tokenScope: CloudKitZoneChangeTokenStore.Scope = scope == .shared ? .shared : .private
            // Capture bytes directly: the ordinary token decoder can clear a corrupt token.
            let originals = ["movies", "ratings"].map { namespace in
                let key = CloudKitZoneChangeTokenStore.tokenKey(namespace: namespace, scope: tokenScope, zoneID: zone)
                return (key, defaults.data(forKey: key))
            }
            let context = GroupContext(id: id, name: "", scope: scope, zoneName: zoneName, ownerName: ownerName)
            let result = try await reader.fetchZoneRecords(context: context)
            try Task.checkCancellation()
            movieRecords = result.records.filter { $0.recordType == "Movie" }
            ratingRecords = result.records.filter { $0.recordType == CloudKitRatingStore.Schema.recordType }
            tokenUpdates = originals.map {
                MovieCacheRecoveryTokenUpdate(key: $0.0, originalData: $0.1, replacementData: result.checkpointData)
            }
        case .legacy:
            movieRecords = try await reader.fetchLegacyMovieRecords(groupId: gid)
            try Task.checkCancellation()
            ratingRecords = try await reader.fetchLegacyRatingRecords(groupId: gid)
            try Task.checkCancellation()
        }

        let zoneRead: Bool
        if case .zone = originalRoute { zoneRead = true } else { zoneRead = false }
        let entries = try decodeMovies(movieRecords, groupId: gid, zoneRead: zoneRead)
        let ratings = try decodeRatings(ratingRecords, groupId: gid, zoneRead: zoneRead)
        let snapshot = MovieCacheRecoverySnapshot(
            entries: entries,
            ratings: MovieStoreCloudRatingSnapshot(ratingsByMovieId: ratings, deletedKeys: [], isFullSnapshot: true),
            checkpoint: MovieCacheRecoveryCheckpoint(
                groupKey: GroupScopedStorage.syncGroupKey(for: gid), route: originalRoute, tokenUpdates: tokenUpdates
            )
        )
        try validateRecoverySnapshot(snapshot, forGroupId: gid)
        return snapshot
    }

    func validateRecoverySnapshot(_ snapshot: MovieCacheRecoverySnapshot, forGroupId groupId: String?) throws {
        guard let checkpoint = snapshot.checkpoint,
              checkpoint.groupKey == GroupScopedStorage.syncGroupKey(for: groupId),
              try route(forGroupId: groupId) == checkpoint.route else {
            throw MovieCacheRecoveryError.routeChanged
        }
        // Validate every namespace before the first write. Commit has no suspension point.
        guard checkpoint.tokenUpdates.allSatisfy({ defaults.data(forKey: $0.key) == $0.originalData }) else {
            throw MovieCacheRecoveryError.checkpointChanged
        }
    }

    func commitRecoverySnapshot(_ snapshot: MovieCacheRecoverySnapshot, forGroupId groupId: String?) throws {
        try validateRecoverySnapshot(snapshot, forGroupId: groupId)
        guard let checkpoint = snapshot.checkpoint else { return }
        for update in checkpoint.tokenUpdates {
            if let data = update.replacementData { defaults.set(data, forKey: update.key) }
            else { defaults.removeObject(forKey: update.key) }
        }
    }

    private func route(forGroupId groupId: String?) throws -> MovieCacheRecoveryRoute {
        guard let gid = CloudKitRouting.normalizedGroupId(groupId) else { return .legacy(groupId: nil) }
        if let context = contextLookup(gid) {
            return .zone(groupId: gid, scope: context.scope, zoneName: context.zoneName, ownerName: context.ownerName)
        }
        if CloudKitRouting.requiresGroupContext(for: gid) {
            throw CloudKitRoutingError.groupContextNotReady(groupId: gid)
        }
        return .legacy(groupId: gid)
    }

    private func decodeMovies(_ records: [CKRecord], groupId: String?, zoneRead: Bool) throws -> [CloudMovieEntry] {
        var entries: [UUID: CloudMovieEntry] = [:]
        for record in records.sorted(by: { $0.recordID.recordName < $1.recordID.recordName }) {
            guard record.recordType == "Movie", let data = record["payload"] as? Data else {
                throw MovieCacheRecoveryError.invalidRecord
            }
            var movie = try JSONDecoder().decode(Movie.self, from: data)
            let fieldGroup = CloudKitRouting.normalizedGroupId(record["groupId"] as? String)
            let payloadGroup = CloudKitRouting.normalizedGroupId(movie.groupId)
            // A missing indexed legacy field can still belong to this group in its payload.
            if zoneRead {
                guard fieldGroup == nil || fieldGroup == groupId,
                      payloadGroup == nil || payloadGroup == groupId else {
                    throw MovieCacheRecoveryError.invalidRecord
                }
            } else if (fieldGroup ?? payloadGroup) != groupId { continue }
            guard entries[movie.id] == nil,
                  fieldGroup == nil || payloadGroup == nil || fieldGroup == payloadGroup else {
                throw MovieCacheRecoveryError.invalidRecord
            }
            if let recordMovieId = UUID(uuidString: record.recordID.recordName), recordMovieId != movie.id {
                throw MovieCacheRecoveryError.invalidRecord
            }
            movie.groupId = groupId
            movie.ratings = []
            entries[movie.id] = CloudMovieEntry(movie: movie, isBacklog: (record["isBacklog"] as? Bool) ?? false)
        }
        return entries.values.sorted { $0.movie.id.uuidString < $1.movie.id.uuidString }
    }

    private func decodeRatings(_ records: [CKRecord], groupId: String?, zoneRead: Bool) throws -> [UUID: [Rating]] {
        var ratings: [UUID: [String: Rating]] = [:]
        for record in records.sorted(by: { $0.recordID.recordName < $1.recordID.recordName }) {
            guard record.recordType == CloudKitRatingStore.Schema.recordType,
                  let movieString = record[CloudKitRatingStore.Schema.movieIdKey] as? String,
                  let movieId = UUID(uuidString: movieString),
                  let data = record[CloudKitRatingStore.Schema.payloadKey] as? Data else {
                throw MovieCacheRecoveryError.invalidRecord
            }
            let fieldGroup = CloudKitRouting.normalizedGroupId(record[CloudKitRatingStore.Schema.groupIdKey] as? String)
            if zoneRead {
                guard fieldGroup == nil || fieldGroup == groupId else { throw MovieCacheRecoveryError.invalidRecord }
            } else if fieldGroup != groupId { continue }
            var rating = try JSONDecoder().decode(Rating.self, from: data)
            let fieldReviewer = (record[CloudKitRatingStore.Schema.reviewerIdKey] as? String).flatMap(UUID.init(uuidString:))
            if let payloadReviewer = rating.reviewerId, let fieldReviewer, payloadReviewer != fieldReviewer {
                throw MovieCacheRecoveryError.invalidRecord
            }
            rating.reviewerId = rating.reviewerId ?? fieldReviewer
                ?? StableID.deterministicUUID(forName: rating.reviewerName, groupId: groupId ?? "__default__")
            rating.updatedAt = (record[CloudKitRatingStore.Schema.updatedAtKey] as? Date)
                ?? rating.updatedAt ?? record.modificationDate
            let key = rating.reviewerId!.uuidString.lowercased()
            if let old = ratings[movieId]?[key], (old.updatedAt ?? .distantPast) >= (rating.updatedAt ?? .distantPast) {
                continue
            }
            ratings[movieId, default: [:]][key] = rating
        }
        return ratings.mapValues { $0.sorted { $0.key < $1.key }.map(\.value) }
    }
}
