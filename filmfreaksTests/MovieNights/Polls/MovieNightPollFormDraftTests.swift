import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFormDraftTests {
    private let now = Date(timeIntervalSince1970: 1_767_225_600)

    @Test func emptyOptionsNeverUseAnImplicitCurrentDate() throws {
        let draft = MovieNightPollCreateDraft()
        #expect(draft.planningTimeZoneID == "Europe/Berlin")
        #expect(draft.options.count == 2)
        #expect(draft.options.allSatisfy { $0.dateText.isEmpty && $0.timeText.isEmpty })
        #expect(throws: (any Error).self) { _ = try draft.options[0].resolved(in: draft.planningTimeZoneID) }
    }

    @Test func componentAndTextResolutionAgreeOnLeapDayAndNeverShiftTheSpringGap() throws {
        let zone = "Europe/Berlin"
        let gap = MovieNightPollLocalTime(year: 2027, month: 3, day: 28, hour: 2, minute: 30)
        let input = MovieNightPollOptionDraft(dateText: "28.03.2027", timeText: "02:30")
        #expect(throws: (any Error).self) { _ = try gap.resolved(in: zone, occurrence: .last) }
        do {
            _ = try input.resolved(in: zone)
            Issue.record("Die fehlende Ortszeit darf nicht verschoben werden.")
        } catch { #expect(error.localizedDescription.contains("andere Uhrzeit")) }
        let invalid = MovieNightPollLocalTime(year: 2027, month: 2, day: 29, hour: 0, minute: 15)
        #expect(throws: (any Error).self) { _ = try invalid.resolved(in: zone) }
        let leap = MovieNightPollLocalTime(year: 2028, month: 2, day: 29, hour: 0, minute: 15)
        let leapInput = MovieNightPollOptionDraft(dateText: "29.02.2028", timeText: "00:15")
        let date = try leap.resolved(in: zone)
        let option = try leapInput.resolved(in: zone)
        #expect(option.utcMinute == 30_589_875 && option.startDate == date)
        let berlin = try #require(TimeZone(identifier: zone))
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        let home = try leapInput.preview(in: zone, deviceTimeZone: berlin)
        let travel = try leapInput.preview(in: zone, deviceTimeZone: newYork)
        #expect(home.contains("29.02.2028") && home.contains("00:15 Uhr"))
        #expect(!home.contains("Bei dir") && travel.hasPrefix(home))
        #expect(travel.contains("28.02.2028") && travel.contains("18:15 Uhr"))
    }

    @Test func berlinOverlapKeepsBothUTCMinutesAndRequiresANewChoiceAfterAnyInputChange() throws {
        let zone = "Europe/Berlin"
        let time = MovieNightPollLocalTime(year: 2027, month: 10, day: 31, hour: 2, minute: 30)
        #expect(throws: (any Error).self) { _ = try time.resolved(in: zone) }
        let first = try time.resolved(in: zone, occurrence: .first)
        let last = try time.resolved(in: zone, occurrence: .last)
        #expect(last.timeIntervalSince(first) == 3_600)
        var draft = MovieNightPollCreateDraft()
        draft.title = "Zeitumstellung"
        draft.options = [
            .init(dateText: "31.10.2027", timeText: "02:30", occurrence: .first),
            .init(dateText: "31.10.2027", timeText: "02:30", occurrence: .last)
        ]
        draft.prepareOptions()
        let content = try command(draft).targetPoll.dateContent()
        #expect(content.planningTimeZoneID == zone)
        #expect(content.options.map(\.utcMinute) == [30_415_710, 30_415_770])
        #expect(content.options.map(\.startDate) == [first, last])
        draft.options[0].timeText = "02:31"
        draft.options[0].timeText = "02:30"
        #expect(draft.options[0].occurrence == nil && draft.options[1].occurrence == .last)
        #expect(throws: (any Error).self) { _ = try command(draft) }
        draft.options[0].occurrence = .first
        draft.options[0].dateText = "25.10.2026"
        #expect(draft.options[0].occurrence == nil)
        draft.planningTimeZoneID = "UTC"
        draft.planningTimeZoneID = zone
        #expect(draft.options.allSatisfy { $0.occurrence == nil })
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
