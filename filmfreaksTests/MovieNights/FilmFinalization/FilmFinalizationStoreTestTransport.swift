import CloudKit
import Foundation
@testable import filmfreaks

@MainActor
final class FilmFinalizationStoreTestTransport: MovieNightCloudWriting, MovieNightPollFinalizationCloudWriting {
    let access = FinalizationCloudTestAccess()
    var online = false
    private(set) var deliveredActivities: [MovieNightActivityEvent] = []
    private(set) var ordinaryEventWriteCount = 0

    init(poll: MovieNightPoll, event: MovieNightEvent, movies: [Movie]) throws {
        try access.install(poll)
        try access.install(event)
        for movie in movies {
            let id = CKRecord.ID(recordName: movie.id.uuidString)
            let record = CKRecord(recordType: "Movie", recordID: id)
            record["payload"] = try JSONEncoder().encode(movie) as CKRecordValue
            record["groupId"] = movie.groupId as CKRecordValue?
            record["isBacklog"] = NSNumber(value: true)
            access.records[id] = record
            access.versions[id] = 1
        }
    }

    private var writer: MovieNightPollFinalizationCloudWriter {
        .init(access: access, now: { PollTestSupport.now })
    }

    func readFinalizationSource(groupID: String, pollID: UUID,
        isCurrent: @escaping @MainActor () -> Bool
    ) async throws -> MovieNightPollFinalizationSource {
        let id = CKRecord.ID(recordName: MovieNightPollIdentity.pollRecordName(groupID: groupID, pollID: pollID))
        guard let record = try await access.fetch(id), isCurrent() else { throw MovieNightPollError.invalidContext }
        return .init(poll: try MovieNightPollRecordCodec.poll(record.record, groupID: groupID), ballots: [])
    }

    func claimFinalization(_ plan: MovieNightPollFinalizationPlan,
        isCurrent: @escaping @MainActor () -> Bool
    ) async throws -> MovieNightPoll {
        try await writer.claim(plan, zoneID: nil, parent: nil, isCurrent: isCurrent)
    }

    func checkFinalizationTarget(_ plan: MovieNightPollFinalizationPlan, poll: MovieNightPoll,
        isCurrent: @escaping @MainActor () -> Bool
    ) async throws {
        try await writer.checkTarget(plan, poll: poll, zoneID: nil, isCurrent: isCurrent)
    }

    func deliverFinalization(_ plan: MovieNightPollFinalizationPlan,
        isCurrent: @escaping @MainActor () -> Bool
    ) async throws -> MovieNightPoll {
        try await writer.deliver(plan, zoneID: nil, parent: nil, isCurrent: isCurrent)
    }

    func authorizeFilmApplication(_ plan: MovieNightPollFinalizationPlan,
        application: MovieNightFilmPollApplication, isCurrent: @escaping @MainActor () -> Bool
    ) async throws -> MovieNightPoll {
        try await writer.authorizeFilmApplication(plan, application: application,
            zoneID: nil, parent: nil, isCurrent: isCurrent)
    }

    func readFilmFinalizationTarget(_ plan: MovieNightPollFinalizationPlan,
        isCurrent: @escaping @MainActor () -> Bool
    ) async throws -> MovieNightEvent {
        try await writer.filmTarget(plan, zoneID: nil, isCurrent: isCurrent).event
    }

    func modifyBatch(groupId: String, saveEvents: [MovieNightEvent], deleteEventIDs: [UUID],
        saveResponses: [MovieNightResponse], deleteResponses: [(eventId: UUID, userId: UUID)],
        saveActivity: [MovieNightActivityEvent], deleteActivityIDs: [UUID],
        savePresets: [MovieRoulettePreset], deletePresetIDs: [UUID]
    ) async throws {
        ordinaryEventWriteCount += saveEvents.count + deleteEventIDs.count
        for activity in saveActivity where !deliveredActivities.contains(where: { $0.id == activity.id }) {
            deliveredActivities.append(activity)
        }
    }
}
