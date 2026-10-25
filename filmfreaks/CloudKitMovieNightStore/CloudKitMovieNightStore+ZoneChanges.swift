//
//  CloudKitMovieNightStore+ZoneChanges.swift
//  filmfreaks
//
//  Split from CloudKitMovieNightStore.swift (P0.3)
//

import Foundation
import CloudKit

extension CloudKitMovieNightStore {

    // MARK: - Zone changes (Sharing-Gruppen)

    struct MovieNightChanges {
        let changedEvents: [MovieNightEvent]
        let deletedEventIDs: [UUID]

        let changedResponses: [MovieNightResponse]
        /// composite response ids as defined by `MovieNightResponse.id`.
        let deletedResponseIDs: [String]

        let changedActivity: [MovieNightActivityEvent]
        let deletedActivityIDs: [UUID]

        let changedPresets: [MovieRoulettePreset]
        let deletedPresetIDs: [UUID]

        let isInitial: Bool
        let pollRead: MovieNightPollCloudRead
        /// The consumer calls this only after confirmed durable adoption.
        /// An abandoned/failed read is replayed from the previous token.
        let commitToken: (@MainActor () -> Void)?

        init(changedEvents: [MovieNightEvent], deletedEventIDs: [UUID],
             changedResponses: [MovieNightResponse], deletedResponseIDs: [String],
             changedActivity: [MovieNightActivityEvent], deletedActivityIDs: [UUID],
             changedPresets: [MovieRoulettePreset], deletedPresetIDs: [UUID],
             isInitial: Bool, pollRead: MovieNightPollCloudRead = .notRequested,
             commitToken: (@MainActor () -> Void)? = nil) {
            self.changedEvents = changedEvents
            self.deletedEventIDs = deletedEventIDs
            self.changedResponses = changedResponses
            self.deletedResponseIDs = deletedResponseIDs
            self.changedActivity = changedActivity
            self.deletedActivityIDs = deletedActivityIDs
            self.changedPresets = changedPresets
            self.deletedPresetIDs = deletedPresetIDs
            self.isInitial = isInitial
            self.pollRead = pollRead
            self.commitToken = commitToken
        }
    }

    /// Holt inkrementelle Aenderungen fuer Zone-basierte Gruppen.
    ///
    /// Fuer legacy/public groups (ohne GroupContext/Zone) wird ein leeres Delta zurueckgegeben.
    func fetchMovieNightChanges(forGroupId groupId: String) async throws -> MovieNightChanges {
        guard let ctx = GroupContextStore.context(forGroupId: groupId) else {
            return MovieNightChanges(
                changedEvents: [], deletedEventIDs: [],
                changedResponses: [], deletedResponseIDs: [],
                changedActivity: [], deletedActivityIDs: [],
                changedPresets: [], deletedPresetIDs: [],
                isInitial: false
            )
        }

        let route = try routedDatabase(forGroupId: groupId)
        guard let zoneID = route.zoneID else {
            return MovieNightChanges(
                changedEvents: [], deletedEventIDs: [],
                changedResponses: [], deletedResponseIDs: [],
                changedActivity: [], deletedActivityIDs: [],
                changedPresets: [], deletedPresetIDs: [],
                isInitial: false
            )
        }

        let scope: CloudKitZoneChangeTokenStore.Scope = (ctx.scope == .shared) ? .shared : .private
        let namespace = "movieNights"
        let previous = CloudKitZoneChangeTokenStore.token(namespace: namespace, scope: scope, zoneID: zoneID)
        let routingRevision = GroupContextStore.revision()

        let fetchResult = try await CloudKitTokenRecovery.fetchZoneChangesWithSingleRecovery(
            database: route.db,
            zoneID: zoneID,
            previousToken: previous,
            clearToken: {
                CloudKitZoneChangeTokenStore.clear(namespace: namespace, scope: scope, zoneID: zoneID)
            }
        )
        let result = fetchResult.changes

        var changedEvents: [MovieNightEvent] = []
        var changedResponses: [MovieNightResponse] = []
        var changedActivity: [MovieNightActivityEvent] = []
        var changedPresets: [MovieRoulettePreset] = []
        var pollBatch = MovieNightPollCloudBatch(isFullSnapshot: !fetchResult.usedPreviousToken)
        var pollProblem: MovieNightPollCloudProblem?

        changedEvents.reserveCapacity(16)
        changedResponses.reserveCapacity(16)
        changedActivity.reserveCapacity(16)
        changedPresets.reserveCapacity(16)

        for record in result.changedRecords {
            switch record.recordType {
            case eventRecordType:
                if let e = decodeEvent(record: record, fallbackGroupId: groupId) {
                    changedEvents.append(e)
                }
            case responseRecordType:
                if let r = decodeResponse(record: record) {
                    changedResponses.append(r)
                }
            case activityRecordType:
                if let a = decodeActivity(record: record, fallbackGroupId: groupId) {
                    changedActivity.append(a)
                }
            case presetRecordType:
                if let preset = decodePreset(record: record, fallbackGroupId: groupId) {
                    changedPresets.append(preset)
                }
            case pollRecordType, ballotRecordType:
                do { try appendPollRecord(record, groupID: groupId, to: &pollBatch) }
                catch { pollProblem = pollCloudProblem(error) }
            default:
                break
            }
        }

        var deletedEventIDs: [UUID] = []
        var deletedResponseIDs: [String] = []
        var deletedActivityIDs: [UUID] = []
        var deletedPresetIDs: [UUID] = []

        deletedEventIDs.reserveCapacity(8)
        deletedResponseIDs.reserveCapacity(8)
        deletedActivityIDs.reserveCapacity(8)
        deletedPresetIDs.reserveCapacity(8)

        for rid in result.deletedRecordIDs {
            guard let type = result.deletedRecordTypesByID[rid] else { continue }
            switch type {
            case eventRecordType:
                if let uuid = UUID(uuidString: rid.recordName) { deletedEventIDs.append(uuid) }
            case activityRecordType:
                if let uuid = UUID(uuidString: rid.recordName) { deletedActivityIDs.append(uuid) }
            case responseRecordType:
                if let parsed = parseResponseRecordName(rid.recordName) {
                    deletedResponseIDs.append(MovieNightResponse.compositeId(eventId: parsed.eventId, userId: parsed.userId))
                }
            case presetRecordType:
                if let uuid = UUID(uuidString: rid.recordName) { deletedPresetIDs.append(uuid) }
            case pollRecordType:
                pollBatch.deletedOpaqueRecordNames.append(rid.recordName)
                if let parsed = MovieNightPollIdentity.parsePollRecordName(rid.recordName), parsed.groupID == groupId {
                    pollBatch.deletedPollIDs.append(parsed.pollID)
                }
            case ballotRecordType:
                pollBatch.deletedOpaqueRecordNames.append(rid.recordName)
                if let parsed = MovieNightPollIdentity.parseBallotRecordName(rid.recordName), parsed.groupID == groupId {
                    pollBatch.deletedBallotIDs.append(rid.recordName)
                }
            default:
                break
            }
        }

        let pollRead: MovieNightPollCloudRead = pollProblem.map { .failed($0) } ?? .complete(pollBatch)
        let canCommitPolls = pollProblem == nil
        return MovieNightChanges(
            changedEvents: changedEvents,
            deletedEventIDs: deletedEventIDs,
            changedResponses: changedResponses,
            deletedResponseIDs: deletedResponseIDs,
            changedActivity: changedActivity,
            deletedActivityIDs: deletedActivityIDs,
            changedPresets: changedPresets,
            deletedPresetIDs: deletedPresetIDs,
            isInitial: !fetchResult.usedPreviousToken,
            pollRead: pollRead,
            commitToken: {
                guard canCommitPolls, GroupContextStore.revision() == routingRevision else { return }
                CloudKitZoneChangeTokenStore.setToken(result.newChangeToken, namespace: namespace, scope: scope, zoneID: zoneID)
            }
        )
    }
}
