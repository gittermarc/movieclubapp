import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningRuleTests {
    @Test func legacyBothDecisionsAreCurrentUntilARealMoveAndNeverReviveOnReturn() throws {
        let event = CompletionTestData.event()
        let accept = MovieNightResponse(eventId: event.id, userId: event.proposerUserId, userName: "A", decision: .accepted)
        let decline = MovieNightResponse(eventId: event.id, userId: UUID(), userName: "B", decision: .declined)
        let raw = [accept, decline]
        #expect(MovieNightEffectiveResponses.project(event: event, response: accept).decision == .accepted)
        #expect(MovieNightEffectiveResponses.project(event: event, response: decline).decision == .declined)
        let moved = try MovieNightEventChange(baseline: event, proposedStart: event.proposedStart.addingTimeInterval(86_400))
            .apply(to: event, actorID: event.proposerUserId)
        let returned = try MovieNightEventChange(baseline: moved, proposedStart: event.proposedStart)
            .apply(to: moved, actorID: event.proposerUserId)
        #expect(moved.status == .open)
        #expect(returned.status == .open)
        let movedTerm = try moved.termIdentity()
        let returnedTerm = try returned.termIdentity()
        #expect(movedTerm != returnedTerm)
        for response in raw {
            #expect(MovieNightEffectiveResponses.project(event: moved, response: response).validity == .needsAnswer)
            #expect(MovieNightEffectiveResponses.project(event: returned, response: response).decision == .pending)
        }
        #expect(raw == [accept, decline])
    }

    @Test func informationChangesKeepLegacyAndBoundAnswersButIdenticalValuesDoNothing() throws {
        let event = CompletionTestData.event()
        let bound = try PlanningTestSupport.bound(.accepted, event: event)
        let movie = MovieNightMovieRef(movieId: UUID(), title: "Film", year: "2026", posterPath: nil, tmdbId: nil)
        let changed = try MovieNightEventChange(baseline: event, note: .set("Treffpunkt"), suggestedMovie: .set(movie))
            .apply(to: event, actorID: event.proposerUserId)
        let changedTerm = try changed.termIdentity()
        let originalTerm = try event.termIdentity()
        #expect(changedTerm == originalTerm)
        #expect(MovieNightEffectiveResponses.project(event: changed, response: bound).decision == .accepted)
        let same = try MovieNightEventChange(baseline: changed, proposedStart: changed.proposedStart,
            note: .set("Treffpunkt"), suggestedMovie: .set(movie)).apply(to: changed, actorID: event.proposerUserId)
        #expect(same == changed)
        let removed = try MovieNightEventChange(baseline: changed, note: .remove, suggestedMovie: .remove)
            .apply(to: changed, actorID: event.proposerUserId)
        #expect(removed.note == nil)
        #expect(removed.suggestedMovie == nil)
        let removedTerm = try removed.termIdentity()
        #expect(removedTerm == originalTerm)
        #expect(MovieNightEffectiveResponses.project(event: removed, response: bound).decision == .accepted)
    }

    @Test func canonicalInstantsSurviveBothDateCodecsAndTimezoneFormattingDoesNotMove() throws {
        var event = CompletionTestData.event()
        event.proposedStart = Date(timeIntervalSince1970: 1_790_000_000.123456)
        let term = try MovieNightTermIdentity(groupID: event.groupId, eventID: event.id, revisionID: UUID(), start: event.proposedStart)
        event.proposedStart = term.date
        event.planningPayload = try MovieNightPlanningPayload(MovieNightPlanningState(term: term, operationID: UUID()))
        let answer = try PlanningTestSupport.bound(.declined, event: event)
        for unix in [true, false] {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = unix ? .secondsSince1970 : .deferredToDate
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = unix ? .secondsSince1970 : .deferredToDate
            let decoded = try decoder.decode(MovieNightEvent.self, from: encoder.encode(event))
            let response = try decoder.decode(MovieNightResponse.self, from: encoder.encode(answer))
            let decodedTerm = try decoded.termIdentity()
            #expect(decodedTerm == term)
            #expect(MovieNightEffectiveResponses.project(event: decoded, response: response).decision == .declined)
        }
        let unchanged = try MovieNightEventChange(baseline: event, proposedStart: Date(timeIntervalSince1970: term.date.timeIntervalSince1970))
            .apply(to: event, actorID: event.proposerUserId)
        #expect(unchanged == event)
    }

    @Test func oldClientDateAndChangedKeysAnswerOverwritesCannotInheritTheNewBinding() throws {
        let event = CompletionTestData.event()
        let response = try PlanningTestSupport.bound(.accepted, event: event)
        var oldClientEvent = event
        oldClientEvent.proposedStart = event.proposedStart.addingTimeInterval(3_600)
        #expect(MovieNightEffectiveResponses.project(event: oldClientEvent, response: response).validity == .needsAnswer)
        var oldClientResponse = response
        oldClientResponse.respondedAt = response.respondedAt.addingTimeInterval(1)
        #expect(MovieNightEffectiveResponses.project(event: event, response: oldClientResponse).validity == .needsAnswer)
        oldClientResponse = response
        oldClientResponse.decision = .declined
        #expect(MovieNightEffectiveResponses.project(event: event, response: oldClientResponse).decision == .pending)
    }

    @Test func opaqueFutureAndWrongJSONTypesRoundTripWithoutAuthorizingChanges() throws {
        for raw in ["{\"schemaVersion\":99,\"future\":\"retain exactly\"}", "broken"] {
            var event = CompletionTestData.event()
            event.planningPayload = MovieNightPlanningPayload(cloudString: raw)
            let data = try CompletionTestData.encode(event)
            let copy = try CompletionTestData.decode(MovieNightEvent.self, data: data)
            #expect(copy.planningPayload?.cloudString == raw)
            #expect(copy.planningIssue != nil)
            #expect(throws: (any Error).self) {
                try MovieNightEventChange(baseline: copy, note: .set("Blockiert")).apply(to: copy, actorID: copy.proposerUserId)
            }
        }
        var event = CompletionTestData.event()
        event.planningPayload = .init(quarantinedJSON: .object(["future": .array([.null, .number(123)])]))
        let data = try CompletionTestData.encode(event)
        let decoded = try CompletionTestData.decode(MovieNightEvent.self, data: data)
        #expect(decoded.planningPayload == event.planningPayload)
    }

    @Test func unsupportedOrDamagedAnswerContextCannotBeOverwrittenByANewAnswer() throws {
        let event = CompletionTestData.event()
        for raw in ["{\"schemaVersion\":900,\"future\":\"keep\"}", "damaged JSON"] {
            let original = MovieNightResponse(eventId: event.id, userId: event.proposerUserId, userName: "Mitglied",
                decision: .accepted, answerContextPayload: .init(cloudString: raw))
            let change = try MovieNightAnswerChange(term: event.termIdentity(), userID: event.proposerUserId,
                userName: "Mitglied", decision: .declined, expectedResponse: original)
            #expect(throws: MovieNightPlanningError.unreadable) {
                _ = try change.response(event: event, current: original, actorID: event.proposerUserId)
            }
            let copy = try CompletionTestData.decode(MovieNightResponse.self, data: CompletionTestData.encode(original))
            #expect(copy.answerContextPayload?.cloudString == raw)
        }
    }
}
