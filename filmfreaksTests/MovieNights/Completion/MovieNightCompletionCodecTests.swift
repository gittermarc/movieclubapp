import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionCodecTests {
    @Test func fractionalConfirmationTimesKeepIdempotentPayloadIdentity() throws {
        let event = CompletionTestData.event()
        let date = Date(timeIntervalSinceReferenceDate: 814_123_456.1234567)
        let completion = MovieNightCompletion(eventID: event.id, groupID: event.groupId,
            completedAt: date, actorUserID: CompletionTestData.actor,
            watchedDate: date.addingTimeInterval(-3_601.1234567))
        let payload = try MovieNightCompletionPayload(completion)
        let decoded = try payload.value(eventID: event.id, groupID: event.groupId)
        #expect(decoded == completion)
        #expect(try MovieNightCompletionPayload(decoded) == payload)
    }

    @Test(arguments: [1, 2, 3])
    func oldSnapshotsWithoutCompletionKeepAllEventsAndStatus(version: Int) throws {
        let events = MovieNightEvent.Status.allCases.map { CompletionTestData.event(status: $0) }
        var json = try #require(JSONSerialization.jsonObject(with: CompletionTestData.encode(
            CompletionTestData.snapshot(events, version: version))) as? [String: Any])
        if version == 1 { json.removeValue(forKey: "activityByGroup") }
        if version < 3 { json.removeValue(forKey: "presetsByGroup") }
        json.removeValue(forKey: "pendingCompletionIDs")
        let decoded = try CompletionTestData.decode(MovieNightLocalPersistence.Snapshot.self,
            data: JSONSerialization.data(withJSONObject: json))
        #expect(decoded.eventsByGroup[CompletionTestData.group] == events)
        #expect(decoded.pendingCompletionIDs.isEmpty)
        #expect(events.map(\.phaseTitle) == ["Vorschlag", "Geplant", "Abgesagt"])
        #expect(MovieNightEvent.Status.allCases.map(\.rawValue) == ["open", "scheduled", "cancelled"])
    }

    @Test(arguments: [false, true])
    func completionRoundTripKeepsActualIdentitiesDatesAndOptionalMovie(withMovie: Bool) throws {
        let event = CompletionTestData.event()
        let movie = MovieNightMovieRef(movieId: UUID(), title: "Anderer Film", year: "2026", posterPath: nil, tmdbId: 42)
        let completion = CompletionTestData.completion(for: event, movie: withMovie ? movie : nil)
        let completed = try CompletionTestData.completed(event, completion: completion)
        let decoded = try CompletionTestData.decode(MovieNightEvent.self, data: CompletionTestData.encode(completed))
        #expect(decoded == completed)
        #expect(decoded.completion == completion)
        #expect(decoded.phaseTitle == "Abgeschlossen")
        #expect(decoded.status == .scheduled)
        #expect(decoded.completion?.watchedDate != event.proposedStart)
        #expect(decoded.completionIssue == nil)
        // The journal's different outer date strategy cannot shift completion dates.
        let journalData = try JSONEncoder().encode(completed)
        let journalEvent = try JSONDecoder().decode(MovieNightEvent.self, from: journalData)
        #expect(journalEvent.completion == completion)
    }

    @Test(arguments: ["{\"schemaVersion\":99,\"extra\":\"keep me\"}", "{broken", "null", "{}"])
    func unknownOrBrokenStringPreservesOriginalAndOtherEvents(raw: String) throws {
        var event = CompletionTestData.event()
        event.completionPayload = .init(cloudString: raw)
        let sibling = CompletionTestData.event()
        let original = CompletionTestData.snapshot([event, sibling])
        let roundTrip = try CompletionTestData.decode(MovieNightLocalPersistence.Snapshot.self,
            data: CompletionTestData.encode(original))
        #expect(roundTrip.eventsByGroup == original.eventsByGroup)
        #expect(roundTrip.eventsByGroup[CompletionTestData.group]?.count == 2)
        #expect(event.completion == nil)
        #expect(event.completionIssue != nil)
        #expect(event.completionPayload?.cloudString == raw)
        #expect(throws: MovieNightCompletionError.self) {
            _ = try event.completionPayload?.value(eventID: event.id, groupID: event.groupId)
        }
    }

    @Test(arguments: ["null", "42", "true", "[1,\"keep\"]", "{\"schemaVersion\":999,\"future\":[1,2]}"])
    func wronglyTypedOptionalFieldIsRetainedInsteadOfDroppingGroup(raw: String) throws {
        let event = CompletionTestData.event()
        let sibling = CompletionTestData.event()
        var json = try #require(JSONSerialization.jsonObject(with: CompletionTestData.encode(event)) as? [String: Any])
        json["completionPayload"] = try JSONSerialization.jsonObject(with: Data(raw.utf8), options: [.fragmentsAllowed])
        let damaged = try CompletionTestData.decode(MovieNightEvent.self, data: JSONSerialization.data(withJSONObject: json))
        let snapshot = CompletionTestData.snapshot([damaged, sibling])
        let decoded = try CompletionTestData.decode(MovieNightLocalPersistence.Snapshot.self,
            data: CompletionTestData.encode(snapshot))
        #expect(decoded.eventsByGroup == snapshot.eventsByGroup)
        #expect(damaged.completionPayload != nil)
        #expect(damaged.completionIssue != nil)
        #expect(damaged.completion == nil)
    }

    @Test func sameNameCannotSubstituteForEventOrGroupIdentity() throws {
        let event = CompletionTestData.event()
        let other = CompletionTestData.event()
        var damaged = event
        damaged.completionPayload = try MovieNightCompletionPayload(CompletionTestData.completion(for: other))
        #expect(damaged.completion == nil)
        #expect(damaged.completionIssue != nil)
        #expect(damaged.proposerName == other.proposerName)
        #expect(MovieNightCompletion.storageKey(eventID: event.id, groupID: "default")
            != MovieNightCompletion.storageKey(eventID: event.id, groupID: "other"))
    }
}
