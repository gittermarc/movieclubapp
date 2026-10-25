import Foundation
@testable import filmfreaks

@MainActor
enum PollSyncTestSupport {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)

    static func poll(group: String, actor: UUID, id: UUID = UUID(), operationID: UUID = UUID()) throws -> MovieNightPoll {
        let content = MovieNightDatePollContent(contentRevision: UUID(), planningTimeZoneID: "Europe/Berlin",
            options: [.init(utcMinute: 30_000_060), .init(utcMinute: 30_000_120)])
        return try MovieNightPoll(id: id, groupId: group, creatorID: actor, title: "Unser Abend", note: nil,
            createdAt: now, updatedAt: now, payload: MovieNightPollPayload(content),
            statusPayload: MovieNightPollPayload(MovieNightPollStatusContent(status: .open)),
            resultEventID: UUID(), revision: operationID)
    }

    static func record(_ poll: MovieNightPoll) -> MovieNightPollRecord {
        MovieNightPollRecord(schemaVersion: 1, command: MovieNightPollCommand(id: poll.revision, mutation: .create(poll)),
            actorID: poll.creatorID, activationID: UUID(), profileActivationID: UUID(),
            poll: poll, ballot: nil, cloudPending: true)
    }

    static func ballot(poll: MovieNightPoll, member: UUID, previous: MovieNightPollBallot? = nil,
                       answers: [MovieNightPollAnswer]) throws -> MovieNightPollRecord {
        let operation = UUID()
        let content = MovieNightDatePollBallotContent(contentRevision: try poll.dateContent().contentRevision, answers: answers)
        let replacement = try MovieNightPollBallot(groupId: poll.groupId, pollID: poll.id, memberID: member,
            revision: operation, updatedAt: now, payload: MovieNightPollPayload(content))
        return MovieNightPollRecord(schemaVersion: 1,
            command: MovieNightPollCommand(id: operation, mutation: .ballot(poll: poll, baseline: previous, replacement: replacement)),
            actorID: member, activationID: UUID(), profileActivationID: UUID(),
            poll: nil, ballot: replacement, cloudPending: true)
    }

    static func update(_ baseline: MovieNightPoll, cancel: Bool = false) throws -> MovieNightPollRecord {
        var poll = baseline
        poll.revision = UUID()
        poll.note = "Geprüfte Änderung"
        if cancel { poll.statusPayload = try MovieNightPollPayload(MovieNightPollStatusContent(status: .cancelled)) }
        return MovieNightPollRecord(schemaVersion: 1,
            command: MovieNightPollCommand(id: poll.revision, mutation: .update(baseline: baseline, replacement: poll)),
            actorID: poll.creatorID, activationID: UUID(), profileActivationID: UUID(), poll: poll, ballot: nil, cloudPending: true)
    }
}

@MainActor
final class PollQueueTestTransport: MovieNightCloudWriting {
    var sent: [[MovieNightPollRecord]] = []
    var attempts = 0
    var afterSave: SnapshotBuildTestGate?
    var failure: Error?

    func savePollChanges(_ records: [MovieNightPollRecord], isCurrent: @escaping @MainActor () -> Bool) async throws {
        guard isCurrent() else { throw MovieNightPollError.invalidContext }
        attempts += 1
        if let failure { throw failure }
        sent.append(records)
        let gate = afterSave
        afterSave = nil
        await gate?.wait()
        guard isCurrent() else { throw MovieNightPollError.invalidContext }
    }

    func modifyBatch(groupId: String, saveEvents: [MovieNightEvent], deleteEventIDs: [UUID],
                     saveResponses: [MovieNightResponse], deleteResponses: [(eventId: UUID, userId: UUID)],
                     saveActivity: [MovieNightActivityEvent], deleteActivityIDs: [UUID],
                     savePresets: [MovieRoulettePreset], deletePresetIDs: [UUID]) async throws {}
}
