import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightEditDraftTests {
    @Test func prefillsFullInstantAndPreservesUntouchedOptionalBytes() throws {
        var event = CompletionTestData.event()
        event.note = "  unveränderte alte Notiz \n"
        var draft = MovieNightEditDraft(event: event)
        #expect(draft.start == event.proposedStart)
        #expect(draft.note == event.note)
        #expect(draft.movie == .unchanged)
        let noop = try draft.change(from: event, operationID: UUID(), at: event.updatedAt)
        #expect(noop.proposedStart == nil && noop.note == .unchanged && noop.suggestedMovie == .unchanged)
        draft.note = " Neue Notiz \n"
        let changed = try draft.change(from: event, operationID: UUID(), at: event.updatedAt)
        let expectedNote: MovieNightOptionalChange<String> = .set("Neue Notiz")
        #expect(changed.note == expectedNote)
        draft.note = ""
        let removed = try draft.change(from: event, operationID: UUID(), at: event.updatedAt)
        #expect(removed.note == .remove)
    }

    @Test func explicitRemoveDiffersFromUnchangedEvenForALegacyEmptyString() throws {
        var event = CompletionTestData.event()
        event.note = ""
        var draft = MovieNightEditDraft(event: event)
        let unchanged = try draft.change(from: event, operationID: UUID(), at: event.updatedAt)
        #expect(unchanged.note == .unchanged)
        draft.removesNote = true
        let removed = try draft.change(from: event, operationID: UUID(), at: event.updatedAt)
        #expect(removed.note == .remove)
    }

    @Test func explicitReviewKeepsOnlyTheUserIntentsAndDoesNotRebaseBeforeTheAction() throws {
        var previous = CompletionTestData.event()
        previous.note = "Alt"
        var draft = MovieNightEditDraft(event: previous)
        draft.start = previous.proposedStart.addingTimeInterval(3_600)
        var latest = previous
        latest.note = "Fremder aktueller Text"
        let snapshot = draft
        let reviewed = try draft.reviewing(latest, previous: previous)
        #expect(draft == snapshot)
        #expect(reviewed.start == draft.start)
        #expect(reviewed.note == latest.note)
        let patch = try reviewed.change(from: latest, operationID: UUID(), at: latest.updatedAt)
        #expect(patch.note == .unchanged)
        #expect(patch.proposedStart == draft.start)
    }
}
