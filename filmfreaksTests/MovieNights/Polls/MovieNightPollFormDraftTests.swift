import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFormDraftTests {
    private let now = Date(timeIntervalSince1970: 1_767_225_600)
    private let halfPastTwo = MovieNightPollStartTime(hour: 2, minute: 30)
    private let zone = "Europe/Berlin"

    @Test func emptyOptionsNeverUseAnImplicitCurrentDate() throws {
        var draft = MovieNightPollCreateDraft()
        #expect(draft.planningTimeZoneID == zone && draft.sharedTime == .standard)
        #expect(draft.options.isEmpty && !draft.hasChanges)
        draft.invitation.title = "Unser Filmabend"
        #expect(throws: (any Error).self) { _ = try command(draft) }
        try draft.apply(.add(day(8)), now: now)
        #expect(throws: (any Error).self) { _ = try command(draft) }
        try draft.apply(.add(day(15)), now: now)
        let content = try command(draft).targetPoll.dateContent()
        #expect(content.options.count == 2)
        for id in draft.options.map(\.id) { draft.removeOption(id: id) }
        #expect(draft.options.isEmpty && draft.hasChanges)
        draft.invitation.title = nil
        #expect(!draft.hasChanges)
    }

    @Test func componentAndCalendarResolutionAgreeOnLeapDayAndNeverShiftTheSpringGap() throws {
        let missing = MovieNightPollDay(year: 2027, month: 3, day: 28)
        let gap = missing.at(halfPastTwo)
        #expect(throws: (any Error).self) { _ = try gap.resolved(in: zone, occurrence: .last) }
        var draft = MovieNightPollCreateDraft()
        do {
            try draft.apply(.add(missing, individual: halfPastTwo), now: now)
            Issue.record("Die fehlende Ortszeit darf nicht verschoben werden.")
        } catch { #expect(error.localizedDescription.contains("andere Uhrzeit")) }
        #expect(draft.options.isEmpty)
        let leap = MovieNightPollDay(year: 2028, month: 2, day: 29)
        let time = MovieNightPollStartTime(hour: 0, minute: 15)
        let date = try leap.at(time).resolved(in: zone)
        try draft.apply(.add(leap, individual: time), now: now)
        let option = try #require(draft.options.first?.value)
        #expect(option.utcMinute == 30_589_875 && option.startDate == date)
        let berlin = try #require(TimeZone(identifier: zone))
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        let home = MovieNightPollTimeLabel(date: date, planningTimeZoneID: zone, deviceTimeZone: berlin).text
        let travel = MovieNightPollTimeLabel(date: date, planningTimeZoneID: zone, deviceTimeZone: newYork).text
        #expect(home.contains("29.02.2028") && home.contains("00:15 Uhr"))
        #expect(!home.contains("Bei dir") && travel.hasPrefix(home))
        #expect(travel.contains("28.02.2028") && travel.contains("18:15 Uhr"))
    }

    @Test func berlinOverlapKeepsBothUTCMinutesAndRequiresANewChoiceAfterAnyInputChange() throws {
        let day = MovieNightPollDay(year: 2027, month: 10, day: 31)
        let time = day.at(halfPastTwo)
        #expect(throws: (any Error).self) { _ = try time.resolved(in: zone) }
        let first = try time.resolved(in: zone, occurrence: .first)
        let last = try time.resolved(in: zone, occurrence: .last)
        #expect(last.timeIntervalSince(first) == 3_600)
        var draft = MovieNightPollCreateDraft()
        draft.invitation.title = "Zeitumstellung"
        try draft.apply(.add(day, individual: halfPastTwo), now: now, occurrences: [day: .last])
        let lastID = try #require(draft.options.first?.id)
        try draft.apply(.add(day, individual: halfPastTwo), now: now, occurrences: [day: .first])
        let content = try command(draft).targetPoll.dateContent()
        #expect(content.planningTimeZoneID == zone && content.options.last?.id == lastID)
        #expect(content.options.map(\.utcMinute) == [30_415_710, 30_415_770])
        #expect(content.options.map(\.startDate) == [first, last])
        let before = draft
        let changed = MovieNightPollStartTime(hour: 2, minute: 31)
        #expect(throws: (any Error).self) { try draft.apply(.change(lastID, changed), now: now) }
        #expect(throws: (any Error).self) {
            try draft.apply(.change(lastID, halfPastTwo), now: now, occurrences: [day: .first])
        }
        #expect(draft == before)
    }

    @Test func strictCivilDatesRejectInvalidCalendarDaysZonesAndSummerTimeGaps() throws {
        let invalid = [
            MovieNightPollLocalTime(year: 2027, month: 2, day: 31, hour: 20, minute: 0),
            MovieNightPollLocalTime(year: 2027, month: 2, day: 29, hour: 0, minute: 15),
            MovieNightPollLocalTime(year: 2026, month: 3, day: 29, hour: 2, minute: 30),
            MovieNightPollLocalTime(year: 2027, month: 6, day: 1, hour: 24, minute: 0),
            MovieNightPollLocalTime(year: 2027, month: 6, day: 1, hour: 20, minute: 60)
        ]
        for option in invalid {
            #expect(throws: (any Error).self) { _ = try option.resolved(in: zone) }
        }
        var draft = MovieNightPollCreateDraft(planningTimeZoneID: "No/SuchZone")
        #expect(throws: (any Error).self) { try draft.apply(.add(day(8)), now: now) }
        #expect(draft.options.isEmpty)
    }

    @Test func repeatedAutumnTimeRequiresAnExplicitOccurrenceAndPreservesBothInstants() throws {
        let day = MovieNightPollDay(year: 2026, month: 10, day: 25)
        let candidates = try day.at(halfPastTwo).candidates(in: zone)
        #expect(candidates.count == 2)
        var draft = MovieNightPollCreateDraft()
        #expect(throws: (any Error).self) { try draft.apply(.add(day, individual: halfPastTwo), now: now) }
        try draft.apply(.add(day, individual: halfPastTwo), now: now, occurrences: [day: .first])
        let first = try #require(draft.options.first)
        try draft.apply(.change(first.id, halfPastTwo), now: now, occurrences: [day: .last])
        let last = try #require(draft.options.first)
        #expect(last.value.utcMinute - first.value.utcMinute == 60)
        #expect(first.id == last.id)
        #expect(last.day.stamp == "25.10.2026" && last.time.text == "02:30")
    }

    @Test func creationPreservesExplicitIdentitiesAndAcceptsTwelveDifferentOptions() throws {
        var draft = MovieNightPollCreateDraft()
        draft.invitation.title = "Unser Filmabend"
        for number in 1...12 { try draft.apply(.add(day(number)), now: now) }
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
        var draft = MovieNightPollCreateDraft()
        draft.invitation.title = "Unser Filmabend"
        try draft.apply(.add(day(1)), now: now)
        try draft.apply(.add(day(2)), now: now)
        let original = draft
        #expect(throws: (any Error).self) { try draft.apply(.add(day(1), individual: .standard), now: now) }
        let past = MovieNightPollDay(year: 2020, month: 1, day: 1)
        #expect(throws: (any Error).self) { try draft.apply(.add(past), now: now) }
        #expect(draft == original)
        draft.invitation.title = String(repeating: "x", count: MovieNightPollLimits.maximumTitleCharacters + 1)
        #expect(throws: (any Error).self) { _ = try command(draft) }
        draft = original
        draft.invitation.note = String(repeating: "x", count: MovieNightPollLimits.maximumNoteCharacters + 1)
        #expect(throws: (any Error).self) { _ = try command(draft) }
    }

    @Test func addingAndRemovingOptionsHonorsLimitsAndKeepsExistingIdentities() throws {
        var draft = MovieNightPollCreateDraft()
        for number in 1...12 { try draft.apply(.add(day(number)), now: now) }
        let full = draft
        #expect(throws: (any Error).self) { try draft.apply(.add(day(13)), now: now) }
        #expect(throws: (any Error).self) { try draft.apply(.add(day(1), individual: halfPastTwo), now: now) }
        #expect(full == draft && Set(draft.options.map(\.id)).count == 12)
        let lastID = try #require(draft.options.last?.id)
        draft.removeOption(id: lastID)
        #expect(draft.options.count == 11 && !draft.options.contains { $0.id == lastID })
        try draft.apply(.add(day(13)), now: now)
        #expect(draft.options.dropLast() == full.options.dropLast())
        #expect(draft.options.last?.id != lastID)
    }

    @Test func monthAndYearAreFromTheSelectedCivilDaysAndOnlyUntouchedTitlesFollowThem() throws {
        var draft = MovieNightPollCreateDraft()
        #expect(!draft.hasChanges && draft.effectiveInvitation.title == "Nächster Filmabend")
        try draft.apply(.add(day(1), individual: .init(hour: 0, minute: 5)), now: now)
        try draft.apply(.add(day(9)), now: now)
        #expect(draft.effectiveInvitation.title == "Filmabend im Januar")
        draft.invitation.note = "Wer bringt Popcorn mit?"
        try draft.apply(.add(.init(year: 2028, month: 1, day: 2)), now: now)
        #expect(draft.effectiveInvitation.title == "Nächster Filmabend")
        let last = try #require(draft.options.last)
        draft.removeOption(id: last.id)
        draft.invitation.title = draft.suggestedTitle
        try draft.apply(.add(.init(year: 2027, month: 2, day: 1)), now: now)
        #expect(draft.suggestedTitle == "Nächster Filmabend")
        #expect(draft.effectiveInvitation.title == "Filmabend im Januar")
        draft.invitation.title = nil
        let sent = try command(draft).targetPoll
        #expect(sent.title == "Nächster Filmabend" && sent.note == draft.invitation.note)
        for empty in ["", "  \n "] {
            draft.invitation.title = empty
            #expect(draft.effectiveInvitation.title == empty)
            #expect(throws: (any Error).self) { _ = try command(draft) }
        }
    }

    @Test func emojiLimitsAndMultilineInvitationReachTheExactCommandAndFinalEvent() throws {
        var draft = MovieNightPollCreateDraft()
        try draft.apply(.add(day(8)), now: now)
        try draft.apply(.add(day(9)), now: now)
        let emoji = "👩🏽‍🚀"
        let title = String(repeating: emoji, count: 80)
        let note = " \n" + String(repeating: emoji, count: 997) + "\n"
        #expect(title.count == 80 && note.count == 1_000)
        draft.invitation.title = title
        for text in ["", note] {
            draft.invitation.note = text
            let poll = try command(draft).targetPoll
            #expect(poll.title == title && poll.note == draft.effectiveInvitation.note)
            let option = try #require(draft.options.first)
            let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
                actorID: poll.creatorID, actorName: "Marc", memberIDs: [poll.creatorID], ballots: [], now: now)
            let expected = text.isEmpty ? title : title + "\n\n" + note
            #expect(plan.resultEvent.note == expected)
            if text.isEmpty {
                var old = poll
                old.note = ""
                let preserved = try MovieNightPollFinalizationPlan(baseline: old, selectedOptionID: option.id,
                    actorID: old.creatorID, actorName: "Marc", memberIDs: [old.creatorID], ballots: [], now: now)
                #expect(preserved.resultEvent.note == title + "\n\n")
            }
        }
        draft.invitation.note += emoji
        #expect(throws: (any Error).self) { _ = try command(draft) }
        #expect(draft.invitation.note.count == 1_001)
        draft.invitation.note = note
        draft.invitation.title = title + emoji
        #expect(throws: (any Error).self) { _ = try command(draft) }
        #expect(draft.effectiveInvitation.title.count == 81)
        #expect(!MovieNightPollInvitation.showsCount(67, limit: 80))
        #expect(MovieNightPollInvitation.showsCount(68, limit: 80))
        #expect(!MovieNightPollInvitation.showsCount(849, limit: 1_000))
        #expect(MovieNightPollInvitation.showsCount(850, limit: 1_000))
    }

    private func day(_ number: Int) -> MovieNightPollDay {
        MovieNightPollDay(year: 2027, month: 1, day: number)
    }

    private func command(_ draft: MovieNightPollCreateDraft) throws -> MovieNightPollCommand {
        try draft.command(groupID: "A", creatorID: PollTestSupport.creator, operationID: UUID(),
            pollID: UUID(), resultEventID: UUID(), contentRevision: UUID(), now: now)
    }
}
