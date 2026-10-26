import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFormDraftTests {
    private let now = Date(timeIntervalSince1970: 1_767_225_600)

    @Test func emptyOptionsNeverUseAnImplicitCurrentDate() throws {
        let draft = MovieNightPollCreateDraft(planningTimeZoneID: "Europe/Berlin")
        #expect(draft.options.count == 2)
        #expect(draft.options.allSatisfy { $0.dateText.isEmpty && $0.timeText.isEmpty })
        #expect(throws: (any Error).self) { _ = try draft.options[0].resolved(in: draft.planningTimeZoneID) }
    }

    @Test func strictCivilDatesRejectInvalidCalendarDaysZonesAndSummerTimeGaps() throws {
        let invalid = [
            MovieNightPollOptionDraft(dateText: "31.02.2027", timeText: "20:00"),
            MovieNightPollOptionDraft(dateText: "29.03.2026", timeText: "02:30"),
            MovieNightPollOptionDraft(dateText: "01.06.2027", timeText: "24:00"),
            MovieNightPollOptionDraft(dateText: "1.6.2027", timeText: "20:00")
        ]
        for option in invalid {
            #expect(throws: (any Error).self) { _ = try option.resolved(in: "Europe/Berlin") }
        }
        let valid = MovieNightPollOptionDraft(dateText: "01.06.2027", timeText: "20:00")
        #expect(throws: (any Error).self) { _ = try valid.resolved(in: "No/SuchZone") }
    }

    @Test func repeatedAutumnTimeRequiresAnExplicitOccurrenceAndPreservesBothInstants() throws {
        var option = MovieNightPollOptionDraft(dateText: "25.10.2026", timeText: "02:30")
        let candidates = try option.candidates(in: "Europe/Berlin")
        #expect(candidates.count == 2)
        #expect(throws: (any Error).self) { _ = try option.resolved(in: "Europe/Berlin") }
        option.occurrence = .first
        let first = try option.resolved(in: "Europe/Berlin")
        option.occurrence = .last
        let last = try option.resolved(in: "Europe/Berlin")
        #expect(last.utcMinute - first.utcMinute == 60)
        #expect(first.id == last.id)
        #expect(option.dateText == "25.10.2026" && option.timeText == "02:30")
    }

    @Test func creationPreservesExplicitIdentitiesAndAcceptsTwelveDifferentOptions() throws {
        var draft = validDraft()
        draft.options = (1...12).map {
            MovieNightPollOptionDraft(dateText: String(format: "%02d.06.2027", $0), timeText: "20:00")
        }
        let operation = UUID(), pollID = UUID(), resultID = UUID(), revision = UUID()
        let command = try draft.command(groupID: "A", creatorID: PollTestSupport.creator,
            operationID: operation, pollID: pollID, resultEventID: resultID,
            contentRevision: revision, now: now)
        guard case .create(let poll) = command.mutation else { Issue.record("Erwartete Erstellung"); return }
        let content = try poll.dateContent()
        #expect(command.id == operation && poll.id == pollID && poll.resultEventID == resultID)
        #expect(content.contentRevision == revision && content.options.count == 12)
        #expect(content.options.map(\.id) == draft.options.map(\.id))
        #expect(content.options.allSatisfy { $0.startDate > now })
        #expect(poll.note == nil)
    }

    @Test func duplicatesPastDatesAndFieldLimitsAreRejectedWithoutChangingInput() throws {
        var draft = validDraft()
        draft.options[1].dateText = draft.options[0].dateText
        let duplicate = draft
        #expect(throws: (any Error).self) { _ = try command(draft) }
        #expect(draft == duplicate)
        draft = validDraft()
        draft.options[0].dateText = "01.01.2020"
        #expect(throws: (any Error).self) { _ = try command(draft) }
        draft = validDraft()
        draft.title = String(repeating: "x", count: MovieNightPollLimits.maximumTitleCharacters + 1)
        #expect(throws: (any Error).self) { _ = try command(draft) }
        draft = validDraft()
        draft.note = String(repeating: "x", count: MovieNightPollLimits.maximumNoteCharacters + 1)
        #expect(throws: (any Error).self) { _ = try command(draft) }
    }

    @Test func addingAndRemovingOptionsHonorsLimitsAndKeepsExistingIdentities() {
        var draft = validDraft()
        let firstIDs = draft.options.map(\.id)
        draft.removeOption(id: firstIDs[0])
        #expect(draft.options.count == 2)
        for _ in 0..<20 { draft.addOption() }
        #expect(draft.options.count == 12)
        #expect(Array(draft.options.prefix(2)).map(\.id) == firstIDs)
        let lastID = draft.options[draft.options.count - 1].id
        draft.removeOption(id: lastID)
        #expect(draft.options.count == 11 && !draft.options.contains { $0.id == lastID })
    }

    private func validDraft() -> MovieNightPollCreateDraft {
        var draft = MovieNightPollCreateDraft(planningTimeZoneID: "Europe/Berlin")
        draft.title = "Unser Filmabend"
        draft.options[0].dateText = "01.06.2027"
        draft.options[0].timeText = "20:00"
        draft.options[1].dateText = "02.06.2027"
        draft.options[1].timeText = "20:00"
        return draft
    }

    private func command(_ draft: MovieNightPollCreateDraft) throws -> MovieNightPollCommand {
        try draft.command(groupID: "A", creatorID: PollTestSupport.creator, operationID: UUID(),
            pollID: UUID(), resultEventID: UUID(), contentRevision: UUID(), now: now)
    }
}
