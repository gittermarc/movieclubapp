import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollApplicationCloudTests {
    @Test func explicitFreshAuthorizationKeepsTheFilmAndProtectsEachNewBaseline() async throws {
        let fixture = try FilmFinalizationCloudFixture()
        let chosen = try fixture.plan(index: 1)
        let access = try fixture.access()
        let writer = MovieNightPollFinalizationCloudWriter(access: access,
            now: { FilmPollModelSupport.now })
        _ = try await writer.claim(chosen, zoneID: nil, parent: nil, isCurrent: { true })
        let move = MovieNightEventChange(baseline: fixture.event,
            proposedStart: fixture.event.proposedStart.addingTimeInterval(3600),
            requestedAt: FilmPollModelSupport.now.addingTimeInterval(1))
        let moved = try move.apply(to: fixture.event, actorID: fixture.event.proposerUserId)
        try access.install(moved)
        await #expect(throws: (any Error).self) {
            _ = try await writer.deliver(chosen, zoneID: nil, parent: nil, isCurrent: { true })
        }
        let first = MovieNightFilmPollApplication(eventBaseline: moved,
            authorizedAt: FilmPollModelSupport.now.addingTimeInterval(2), actorID: chosen.actorID)
        access.loseAcknowledgements = [access.saves + 1]
        let authorized = try await writer.authorizeFilmApplication(chosen,
            application: first, zoneID: nil, parent: nil, isCurrent: { true })
        let firstApplications = try authorized.finalizationFilmApplications()
        #expect(firstApplications == [first])
        let secondMove = MovieNightEventChange(baseline: moved,
            proposedStart: moved.proposedStart.addingTimeInterval(3600),
            requestedAt: FilmPollModelSupport.now.addingTimeInterval(3))
        let movedAgain = try secondMove.apply(to: moved, actorID: fixture.event.proposerUserId)
        try access.install(movedAgain)
        let saves = access.saves
        await #expect(throws: (any Error).self) {
            _ = try await writer.deliver(chosen, zoneID: nil, parent: nil, isCurrent: { true })
        }
        #expect(access.saves == saves)
        let second = MovieNightFilmPollApplication(eventBaseline: movedAgain,
            authorizedAt: FilmPollModelSupport.now.addingTimeInterval(4), actorID: chosen.actorID)
        let reauthorized = try await writer.authorizeFilmApplication(chosen,
            application: second, zoneID: nil, parent: nil, isCurrent: { true })
        let freshApplications = try reauthorized.finalizationFilmApplications()
        #expect(freshApplications == [first, second])
        let beforeStaleAcknowledgementSaves = access.saves
        let staleAck = try await writer.authorizeFilmApplication(chosen,
            application: first, zoneID: nil, parent: nil, isCurrent: { true })
        let afterStaleAck = try staleAck.finalizationFilmApplications()
        #expect(afterStaleAck == [first, second])
        #expect(access.saves == beforeStaleAcknowledgementSaves)
        let changedOldAuthorization = MovieNightFilmPollApplication(authorizationID: first.authorizationID,
            eventBaseline: first.eventBaseline, authorizedAt: first.authorizedAt.addingTimeInterval(1),
            actorID: first.actorID)
        await #expect(throws: MovieNightPollFinalizationCloudError.sourceConflict) {
            _ = try await writer.authorizeFilmApplication(chosen, application: changedOldAuthorization,
                zoneID: nil, parent: nil, isCurrent: { true })
        }
        let unrecordedOldAuthorization = MovieNightFilmPollApplication(eventBaseline: first.eventBaseline,
            authorizedAt: first.authorizedAt, actorID: first.actorID)
        await #expect(throws: (any Error).self) {
            _ = try await writer.authorizeFilmApplication(chosen, application: unrecordedOldAuthorization,
                zoneID: nil, parent: nil, isCurrent: { true })
        }
        #expect(access.saves == beforeStaleAcknowledgementSaves)
        let resolved = try await writer.deliver(chosen, zoneID: nil, parent: nil, isCurrent: { true })
        let historical = try resolved.finalizationPlan()
        #expect(historical == chosen)
        let eventID = CKRecord.ID(recordName: fixture.event.id.uuidString)
        let targetRecord = try #require(access.records[eventID])
        let target = try MovieNightPlanningRecordCodec.event(targetRecord, groupID: fixture.poll.groupId)
        #expect(target.proposedStart == movedAgain.proposedStart)
        #expect(target.suggestedMovie == chosen.filmDecision?.selectedMovie)
        #expect(access.eventCount() == 1)
        let beforeResolvedAcknowledgementSaves = access.saves
        let historicalAck = try await writer.authorizeFilmApplication(chosen,
            application: first, zoneID: nil, parent: nil, isCurrent: { true })
        #expect(historicalAck == resolved)
        #expect(access.saves == beforeResolvedAcknowledgementSaves)
    }

    @Test func authorizationReadbackRetainsANewerAppendedAuthorization() async throws {
        let fixture = try FilmFinalizationCloudFixture()
        let chosen = try fixture.plan(index: 1)
        let access = try fixture.access()
        let writer = MovieNightPollFinalizationCloudWriter(access: access,
            now: { FilmPollModelSupport.now })
        _ = try await writer.claim(chosen, zoneID: nil, parent: nil, isCurrent: { true })
        let move = MovieNightEventChange(baseline: fixture.event,
            proposedStart: fixture.event.proposedStart.addingTimeInterval(3600),
            requestedAt: FilmPollModelSupport.now.addingTimeInterval(1))
        let moved = try move.apply(to: fixture.event, actorID: chosen.actorID)
        try access.install(moved)
        let first = MovieNightFilmPollApplication(eventBaseline: moved,
            authorizedAt: FilmPollModelSupport.now.addingTimeInterval(2), actorID: chosen.actorID)
        let secondMove = MovieNightEventChange(baseline: moved,
            proposedStart: moved.proposedStart.addingTimeInterval(3600),
            requestedAt: FilmPollModelSupport.now.addingTimeInterval(3))
        let movedAgain = try secondMove.apply(to: moved, actorID: chosen.actorID)
        let second = MovieNightFilmPollApplication(eventBaseline: movedAgain,
            authorizedAt: FilmPollModelSupport.now.addingTimeInterval(4), actorID: chosen.actorID)
        let remoteHistory = try chosen.applicationPoll(filmApplications: [first, second], deliveryAttemptID: nil)
        access.beforeSave = { _ in
            try access.install(movedAgain)
            try access.install(remoteHistory)
        }
        let saves = access.saves
        let acknowledged = try await writer.authorizeFilmApplication(chosen, application: first,
            zoneID: nil, parent: nil, isCurrent: { true })
        #expect(acknowledged == remoteHistory)
        #expect(access.saves == saves)
        let eventID = CKRecord.ID(recordName: movedAgain.id.uuidString)
        let record = try #require(access.records[eventID])
        let target = try MovieNightPlanningRecordCodec.event(record, groupID: chosen.groupID)
        #expect(target.proposedStart == movedAgain.proposedStart)
        #expect(target.suggestedMovie == movedAgain.suggestedMovie)
    }

    @Test func competingDevicesBindOneMovieAndLostAcknowledgementsReadTheSameOperation() async throws {
        let fixture = try FilmFinalizationCloudFixture()
        let first = try fixture.plan(index: 0)
        let second = try fixture.plan(index: 1)
        let access = try fixture.access()
        let writer = MovieNightPollFinalizationCloudWriter(access: access,
            now: { FilmPollModelSupport.now })
        access.beforeSave = { _ in
            _ = try await writer.claim(second, zoneID: nil, parent: nil, isCurrent: { true })
        }
        await #expect(throws: MovieNightPollFinalizationCloudError.sourceConflict) {
            _ = try await writer.claim(first, zoneID: nil, parent: nil, isCurrent: { true })
        }
        let claimed = try await writer.claim(second, zoneID: nil, parent: nil, isCurrent: { true })
        let claimPlan = try claimed.finalizationPlan()
        #expect(claimPlan == second)
        #expect(access.eventCount() == 1)
        let remaining = Set((access.saves + 1)...(access.saves + 6))
        access.loseAcknowledgements = remaining
        let resolved = try await writer.deliver(second, zoneID: nil, parent: nil, isCurrent: { true })
        let status = try resolved.status()
        #expect(status == .resolved)
        let saves = access.saves
        let repeated = try await writer.deliver(second, zoneID: nil, parent: nil, isCurrent: { true })
        #expect(repeated == resolved)
        #expect(access.saves == saves)
        #expect(access.eventCount() == 1)
        let repeatedPlan = try repeated.finalizationPlan()
        #expect(repeatedPlan == second)
    }

    @Test func lostInitialClaimAcknowledgementCannotReplaceTheChosenRouletteResult() async throws {
        let fixture = try FilmFinalizationCloudFixture()
        let chosen = try fixture.plan(index: 1)
        let access = try fixture.access()
        access.loseAcknowledgements = [1]
        let writer = MovieNightPollFinalizationCloudWriter(access: access,
            now: { FilmPollModelSupport.now })
        let claim = try await writer.claim(chosen, zoneID: nil, parent: nil, isCurrent: { true })
        let stored = try claim.finalizationPlan()
        #expect(stored == chosen)
        let restarted = MovieNightPollFinalizationCloudWriter(access: access,
            now: { FilmPollModelSupport.now })
        let resumed = try await restarted.deliver(chosen, zoneID: nil, parent: nil, isCurrent: { true })
        let resumedPlan = try resumed.finalizationPlan()
        #expect(resumedPlan?.selectedOptionID == chosen.selectedOptionID)
        #expect(resumedPlan?.filmDecision?.method == .noVotesRoulette)
        #expect(access.eventCount() == 1)
    }

    @Test func changedTargetAndRemovedMovieNeverProduceCopiesOrOverwriteTheEvent() async throws {
        for change in 0..<5 {
            let fixture = try FilmFinalizationCloudFixture()
            let chosen = try fixture.plan(index: 1)
            let access = try fixture.access()
            let writer = MovieNightPollFinalizationCloudWriter(access: access,
                now: { FilmPollModelSupport.now })
            _ = try await writer.claim(chosen, zoneID: nil, parent: nil, isCurrent: { true })
            var current = fixture.event
            let opaqueCompletion = "{\"schemaVersion\":999,\"preserved\":true}"
            if change == 0 { current.proposedStart = current.proposedStart.addingTimeInterval(60) }
            if change == 1 { current.suggestedMovie = MovieNightMovieRef(movie: fixture.movies[0]) }
            if change == 2 { current.status = .cancelled }
            if change == 4 {
                access.records.removeValue(forKey: CKRecord.ID(recordName: fixture.movies[1].id.uuidString))
            } else {
                try access.install(current)
                if change == 3 { try access.installRawCompletionPayload(opaqueCompletion, eventID: current.id) }
            }
            let saves = access.saves
            await #expect(throws: (any Error).self) {
                _ = try await writer.deliver(chosen, zoneID: nil, parent: nil, isCurrent: { true })
            }
            #expect(access.saves == saves)
            #expect(access.eventCount() == 1)
            if change == 3 {
                let eventID = CKRecord.ID(recordName: fixture.event.id.uuidString)
                let target = try #require(access.records[eventID])
                #expect(target[MovieNightCloudCompletionField.name] as? String == opaqueCompletion)
            }
            let pollID = CKRecord.ID(recordName:
                MovieNightPollIdentity.pollRecordName(groupID: fixture.poll.groupId, pollID: fixture.poll.id))
            let record = try #require(access.records[pollID])
            let bound = try MovieNightPollRecordCodec.poll(record, groupID: fixture.poll.groupId)
            let boundPlan = try bound.finalizationPlan()
            #expect(boundPlan == chosen)
        }
    }

    @Test func laterManualFilmChangeAfterAppliedProofIsNeverResetByAnOldDelivery() async throws {
        let fixture = try FilmFinalizationCloudFixture()
        let chosen = try fixture.plan(index: 1)
        let access = try fixture.access()
        let writer = MovieNightPollFinalizationCloudWriter(access: access,
            now: { FilmPollModelSupport.now })
        _ = try await writer.claim(chosen, zoneID: nil, parent: nil, isCurrent: { true })
        _ = try await writer.deliver(chosen, zoneID: nil, parent: nil, isCurrent: { true })
        let applied = try chosen.patchedTarget(fixture.event)
        let edit = MovieNightEventChange(baseline: applied,
            suggestedMovie: .set(MovieNightMovieRef(movie: fixture.movies[0])),
            requestedAt: FilmPollModelSupport.now.addingTimeInterval(5))
        let manual = try edit.apply(to: applied, actorID: fixture.event.proposerUserId)
        try access.install(manual)
        let saves = access.saves
        _ = try await writer.deliver(chosen, zoneID: nil, parent: nil, isCurrent: { true })
        #expect(access.saves == saves)
        let eventID = CKRecord.ID(recordName: fixture.event.id.uuidString)
        let actual = try #require(access.records[eventID])
        #expect(actual["movieTitle"] as? String == manual.suggestedMovie?.title)
        #expect(actual["movieId"] as? String == manual.suggestedMovie?.movieId.uuidString)
    }
}

@MainActor
private struct FilmFinalizationCloudFixture {
    let movies: [Movie]
    let event: MovieNightEvent
    let poll: MovieNightPoll

    init() throws {
        movies = [FilmPollModelSupport.movie(title: "Erster Film"),
            FilmPollModelSupport.movie(title: "Zweiter Film")]
        event = FilmPollModelSupport.event()
        poll = try FilmPollModelSupport.poll(movies: movies, event: event)
    }

    func plan(index: Int) throws -> MovieNightPollFinalizationPlan {
        let options = try poll.filmContent().options
        return try MovieNightPollFinalizationPlan(baseline: poll,
            selectedOptionID: options[index].id, actorID: poll.creatorID, actorName: "Ersteller",
            memberIDs: [poll.creatorID], ballots: [],
            candidates: MovieNightFilmPollCandidates(groupID: poll.groupId, backlogMovies: movies),
            event: event, method: .noVotesRoulette, now: FilmPollModelSupport.now).canonicalized()
    }

    func access() throws -> FinalizationCloudTestAccess {
        let access = FinalizationCloudTestAccess()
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
        return access
    }
}
