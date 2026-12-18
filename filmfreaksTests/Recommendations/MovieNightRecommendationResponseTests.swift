import Foundation
import Testing
@testable import filmfreaks

struct MovieNightRecommendationResponseTests {
    private typealias E = MovieNightRecommendationExample
    private typealias Club = MovieTasteClubFixture

    @Test func currentResponseWinsOverNewerStaleHistoryInEitherOrder() throws {
        let next = try moved(E.event, start: E.event.proposedStart.addingTimeInterval(3600), revision: 31)
        let staleNo = try E.bound(Club.frequent, to: E.event, decision: .declined, after: 100)
        let currentYes = try E.bound(Club.frequent, to: next)
        let staleYes = try E.bound(Club.generous, to: E.event, after: 200)
        let currentNo = try E.bound(Club.generous, to: next, decision: .declined)
        let legacyYes = E.response(Club.strict)
        let rows = [staleNo, currentYes, staleYes, currentNo, legacyYes]
        for answers in [rows, Array(rows.reversed())] {
            let input = E.input(answers, evening: next)
            let counts = MovieNightEffectiveResponses.counts(event: next, responses: answers,
                                                            members: Set(Club.members.map(\.id)))
            #expect(input.acceptedMemberIDs == [Club.frequent.id])
            #expect(counts.accepted == input.acceptedMemberIDs.count)
            #expect(counts.declined == 1)
            #expect(counts.needsAnswer == 1)
            #expect(input.calculate().orderedIDs == [Club.id(22), Club.id(21)])
        }
    }

    @Test func legacyResponsesAndExactTiesUseTheExistingPreferenceRule() throws {
        let old = E.response(Club.strict)
        let pending = E.response(Club.strict, .pending, after: 10)
        let yes = E.response(Club.frequent)
        let no = E.response(Club.frequent, .declined)
        var sibling = E.response(Club.generous)
        sibling.eventId = Club.id(50)
        for rows in [[old, pending, yes, no, sibling], [sibling, no, yes, pending, old]] {
            let input = E.input(rows)
            #expect(input.acceptedMemberIDs == [Club.frequent.id])
            #expect(input.calculate().acceptedCount == 1)
        }
        let scheduled = try MovieNightEventChange(operationID: Club.id(38), baseline: E.event,
            scheduling: .establish, requestedAt: Club.date).apply(to: E.event, actorID: Club.strict.id)
        #expect(E.input([], evening: scheduled).acceptedMemberIDs.isEmpty)
        #expect(E.input([yes], evening: scheduled).acceptedMemberIDs == [Club.frequent.id])
    }

    @Test func sameWallTimeCannotResurrectAnEarlierRevision() throws {
        let first = try moved(E.event, start: E.event.proposedStart.addingTimeInterval(3600), revision: 31)
        let second = try moved(first, start: E.event.proposedStart, revision: 32)
        let original = try E.bound(Club.frequent, to: E.event)
        #expect(E.input([original], evening: second).acceptedMemberIDs.isEmpty)
        let current = try E.bound(Club.frequent, to: second)
        var sameMillisecond = second
        sameMillisecond.proposedStart = second.proposedStart.addingTimeInterval(0.0001)
        #expect(E.input([current], evening: sameMillisecond).acceptedMemberIDs == [Club.frequent.id])
        var changedStart = second
        changedStart.proposedStart = second.proposedStart.addingTimeInterval(0.001)
        #expect(E.input([current], evening: changedStart).acceptedMemberIDs.isEmpty)
    }

    @Test func contextMustMatchTermUserDecisionAndTimestamp() throws {
        var otherGroup = E.event
        otherGroup.groupId = "kino-west"
        var otherEvent = E.event
        otherEvent.id = Club.id(48)
        var changedDecision = try E.bound(Club.frequent, to: E.event, decision: .declined)
        changedDecision.decision = .accepted
        var changedTime = try E.bound(Club.frequent, to: E.event)
        changedTime.respondedAt = Club.date.addingTimeInterval(1)
        var changedUser = try E.bound(Club.strict, to: E.event)
        changedUser.userId = Club.frequent.id
        var unreadable = E.response(Club.frequent)
        unreadable.answerContextPayload = MovieNightPlanningPayload(cloudString: "{}")
        let answers = [try E.bound(Club.frequent, to: otherGroup), try E.bound(Club.frequent, to: otherEvent),
                       changedDecision, changedTime, changedUser, unreadable]
        for row in answers {
            #expect(E.input([row]).acceptedMemberIDs.isEmpty)
        }
        var cancelled = E.event
        cancelled.status = .cancelled
        #expect(E.input([E.response(Club.frequent)], evening: cancelled).acceptedMemberIDs.isEmpty)
    }

    private func moved(_ event: MovieNightEvent, start: Date, revision: UInt8) throws -> MovieNightEvent {
        try MovieNightEventChange(operationID: Club.id(revision), baseline: event, proposedStart: start,
                                  requestedAt: Club.date).apply(to: event, actorID: event.proposerUserId)
    }
}
