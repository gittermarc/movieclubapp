import CloudKit
import Foundation
@testable import filmfreaks

@MainActor
enum FilmPollTestSupport {
    static func movies(groupID: String) -> [Movie] {
        ["Erster Film", "Zweiter Film", "Dritter Film"].map { title in
            var movie = Movie(title: title, year: "2024")
            movie.groupId = groupID
            return movie
        }
    }

    static func command(event: MovieNightEvent, movies: [Movie],
                        source: MovieNightFilmPollSource? = nil) throws -> MovieNightPollCommand {
        try MovieNightPollCommand.createFilmPoll(event: event, creatorID: event.proposerUserId,
            title: "Was schauen wir?", options: movies.map {
                MovieNightPollFilmOption(movieRef: MovieNightMovieRef(movie: $0))
            }, source: source, now: PollTestSupport.now)
    }

    static func poll(_ command: MovieNightPollCommand) throws -> MovieNightPoll {
        guard case .create(let poll) = command.mutation else { throw MovieNightPollError.unreadable }
        return poll
    }

    static func record(_ command: MovieNightPollCommand, actor: UUID) throws -> MovieNightPollRecord {
        let change: MovieNightPollChange
        switch command.mutation {
        case .create:
            change = try command.apply(currentPoll: nil, currentBallot: nil,
                actorID: actor, now: PollTestSupport.now)
        case .update(let baseline, _):
            change = try command.apply(currentPoll: baseline, currentBallot: nil,
                actorID: actor, now: PollTestSupport.now)
        case .ballot(let poll, let baseline, _):
            change = try command.apply(currentPoll: poll, currentBallot: baseline,
                actorID: actor, now: PollTestSupport.now)
        }
        return MovieNightPollRecord(command: command, actorID: actor, activationID: UUID(),
            profileActivationID: UUID(), poll: change.poll, ballot: change.ballot, cloudPending: true)
    }

    static func commit(_ command: MovieNightPollCommand, actor: UUID,
                       to local: MovieNightLocalPersistence) async throws -> MovieNightLocalPersistence.PollReceipt {
        try await local.commitPoll(command, actorID: actor, activationID: UUID(),
            profileActivationID: UUID(), cloudPending: true,
            permit: MovieNightCompletionPermit(), now: PollTestSupport.now)
    }

    static func seedEvent(_ event: MovieNightEvent, in local: MovieNightLocalPersistence) async throws {
        var snapshot = try await local.loadConfirmed()
        snapshot.eventsByGroup[event.groupId] = [event]
        try await local.commitSnapshot(snapshot)
    }

    static func seed(_ fixture: CompletionWorkflowFixture) async throws -> MovieNightPoll {
        var second = Movie(title: "Zweiter zulässiger Film", year: "2025")
        second.groupId = fixture.group
        fixture.movies.backlogMovies = [fixture.backlog, second]
        fixture.persistence.flushPendingWritesForTesting()
        let create = try command(event: fixture.event, movies: fixture.movies.backlogMovies)
        let outcome = await fixture.nights.performPoll(create, authority: fixture.planningAuthority(),
            now: PollTestSupport.now)
        guard outcome == .confirmed(create.id),
              let poll = fixture.nights.pollsByGroup[fixture.group]?.first else {
            throw MovieNightPollError.storage
        }
        return poll
    }

    static func install(_ event: MovieNightEvent, in access: PollCloudRecordAccess) throws {
        let record = CKRecord(recordType: "MovieNightEvent", recordID: CKRecord.ID(recordName: event.id.uuidString))
        MovieNightEventCloudWriter(access: access).applyOrdinaryFields(event, to: record)
        try MovieNightCloudCompletionField.apply(event, to: record)
        access.records[record.recordID] = record
        access.revisions[record.recordID, default: 0] += 1
    }
}
