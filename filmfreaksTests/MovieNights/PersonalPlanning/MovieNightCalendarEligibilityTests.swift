import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCalendarEligibilityTests {
    private let now = Date(timeIntervalSince1970: 1_790_000_000)

    private func event() -> MovieNightEvent {
        MovieNightEvent(groupId: "calendar-club", proposedStart: now.addingTimeInterval(600),
            createdAt: now, updatedAt: now, proposerUserId: UUID(), proposerName: "Alex")
    }

    private func validate(_ event: MovieNightEvent, members: Set<UUID>? = nil,
                          responses: [MovieNightResponse] = []) throws -> MovieNightEvent {
        try MovieNightCalendarEligibility.validate(eventID: event.id, groupID: event.groupId,
            events: [event], responses: responses, memberIDs: members, now: now)
    }

    @Test func automaticAndExplicitSchedulingUseTheEffectiveProjection() throws {
        let automatic = event()
        let response = try PlanningTestSupport.bound(.accepted, event: automatic)
        let automaticValue = try validate(automatic, members: [automatic.proposerUserId], responses: [response])
        #expect(automaticValue == automatic)
        var explicit = automatic
        explicit.schedulingPayload = try MovieNightPlanningPayload(MovieNightSchedulingState(kind: .established,
            term: explicit.termIdentity(), operationID: UUID(), memberID: explicit.proposerUserId,
            memberName: "Alex", changedAt: now))
        let explicitValue = try validate(explicit, members: nil)
        #expect(explicitValue == explicit)
        let declined = try PlanningTestSupport.bound(.declined, event: explicit)
        let withDecline = try validate(explicit, members: [explicit.proposerUserId], responses: [declined])
        #expect(withDecline == explicit)
    }

    @Test func unknownOrEmptyMemberBasisAndRawScheduledDoNotInventUnanimity() {
        var candidate = event()
        candidate.status = .scheduled
        #expect(throws: MovieNightCalendarError.notScheduled) { try validate(candidate) }
        #expect(throws: MovieNightCalendarError.notScheduled) { try validate(candidate, members: []) }
        #expect(throws: MovieNightCalendarError.notScheduled) {
            try validate(candidate, members: [candidate.proposerUserId])
        }
    }

    @Test(arguments: ["past", "now", "completed", "planning", "scheduling", "cancelled", "declined", "open"])
    func allSourceBlockersAreRejected(kind: String) throws {
        var candidate = event()
        var responses = [try PlanningTestSupport.bound(.accepted, event: candidate)]
        switch kind {
        case "past": candidate.proposedStart = now.addingTimeInterval(-1)
        case "now": candidate.proposedStart = now
        case "completed": candidate.completionPayload = MovieNightCompletionPayload(cloudString: "unreadable")
        case "planning": candidate.planningPayload = MovieNightPlanningPayload(cloudString: "unreadable")
        case "scheduling": candidate.schedulingPayload = MovieNightPlanningPayload(cloudString: "unreadable")
        case "cancelled": candidate.status = .cancelled
        case "declined": responses = [try PlanningTestSupport.bound(.declined, event: candidate)]
        default: responses = []
        }
        #expect(throws: MovieNightCalendarError.self) {
            try validate(candidate, members: [candidate.proposerUserId], responses: responses)
        }
    }

    @Test func missingDuplicateAndWrongOriginalGroupAreRejected() throws {
        let candidate = event()
        for values in [[], [candidate, candidate]] {
            #expect(throws: MovieNightCalendarError.missingEvent) {
                try MovieNightCalendarEligibility.validate(eventID: candidate.id, groupID: candidate.groupId,
                    events: values, responses: [], memberIDs: [], now: now)
            }
        }
        #expect(throws: MovieNightCalendarError.missingEvent) {
            try MovieNightCalendarEligibility.validate(eventID: candidate.id, groupID: "another-club",
                events: [candidate], responses: [], memberIDs: [], now: now)
        }
    }

    @Test func staleAnswersAndAdditionalOpenMembersCannotScheduleAnEvening() throws {
        let original = event()
        let accepted = try PlanningTestSupport.bound(.accepted, event: original)
        var moved = original
        moved.proposedStart = moved.proposedStart.addingTimeInterval(600)
        #expect(throws: MovieNightCalendarError.notScheduled) {
            try validate(moved, members: [original.proposerUserId], responses: [accepted])
        }
        #expect(throws: MovieNightCalendarError.notScheduled) {
            try validate(original, members: [original.proposerUserId, UUID()], responses: [accepted])
        }
    }

    @Test func prefillPreservesKnownStartGroupNoteAndExplicitlySuggestsTwoHours() throws {
        var candidate = event()
        candidate.note = "Bitte Snacks mitbringen. Ort klären wir später."
        candidate.suggestedMovie = MovieNightMovieRef(movieId: UUID(), title: "Unser Film",
            year: "1995", posterPath: nil, tmdbId: nil)
        let source = try MovieNightCalendarSource(event: candidate, groupName: "Unser Club")
        let draft = MovieNightCalendarDraft(source: source)
        #expect(draft.title == "Filmabend: Unser Film")
        #expect(draft.start == candidate.proposedStart)
        #expect(draft.end.timeIntervalSince(draft.start) == 7_200)
        #expect(draft.notes?.contains("Unser Club") == true)
        #expect(draft.notes?.contains(candidate.note!) == true)
        #expect(draft.notes?.contains("veränderbarer Vorschlag") == true)
        #expect(draft.location == nil)
        #expect(draft.url == nil)
        candidate.suggestedMovie = nil
        let withoutFilm = MovieNightCalendarDraft(source: try MovieNightCalendarSource(event: candidate, groupName: ""))
        #expect(withoutFilm.title == "Filmabend")
        #expect(withoutFilm.notes?.contains(candidate.groupId) == true)
    }
}
