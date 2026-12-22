import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollSharedTimeTests {
    private let now = Date(timeIntervalSince1970: 1_767_225_600)
    private let time = MovieNightPollStartTime(hour: 2, minute: 30)
    private let autumn = MovieNightPollDay(year: 2027, month: 10, day: 31)

    @Test func springGapOrAutumnChoiceCannotPartiallyMoveBoundDates() throws {
        var draft = MovieNightPollCreateDraft()
        let normal = MovieNightPollDay(year: 2027, month: 1, day: 8)
        let spring = MovieNightPollDay(year: 2027, month: 3, day: 28)
        for day in [normal, spring, autumn] { try draft.apply(.add(day), now: now) }
        let original = draft
        do {
            try draft.apply(.shared(time), now: now)
            Issue.record("Die Umstellung muss an der fehlenden Zeit scheitern.")
        } catch let issue as MovieNightPollDayIssue {
            #expect(issue.day == spring && issue.candidates.isEmpty && draft == original)
        }
        let id = try #require(draft.options.first { $0.day == spring }?.id)
        try draft.apply(.change(id, .standard), now: now)
        let detached = draft
        do {
            try draft.apply(.shared(time), now: now)
            Issue.record("Das Vorkommen der Herbstzeit fehlt.")
        } catch let issue as MovieNightPollDayIssue {
            #expect(issue.day == autumn && issue.candidates.count == 2 && draft == detached)
        }
        try draft.apply(.shared(time), now: now, occurrences: [autumn: .last])
        #expect(draft.options.map(\.time) == [time, .standard, time])
        #expect(draft.options.map(\.id) == original.options.map(\.id))
        #expect(draft.options.last?.occurrence == .last)
    }

    @Test func correctionToADifferentRepeatedMinuteCannotRestoreTheRejectedDefault() async throws {
        try await withPlanningFixture { f in
            let model = MovieNightPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
                makeAuthority: { f.planningAuthority() }, now: { PollTestSupport.now })
            model.setSharedTime(time)
            model.tap(autumn)
            model.correct(autumn)
            let first = try #require(model.timeSession?.issue)
            model.choose(.first, for: first)
            let changed = MovieNightPollStartTime(hour: 2, minute: 31)
            model.updateTime(changed)
            model.commitTime()
            let issue = try #require(model.timeSession?.issue)
            #expect(model.draft.options.isEmpty && model.timeSession?.occurrences.isEmpty == true)
            model.choose(.last, for: issue)
            model.commitTime()
            let option = try #require(model.draft.options.first)
            #expect(!option.isShared && option.time == changed && option.occurrence == .last)
            #expect(option.value.utcMinute == 30_415_771 && model.draft.sharedTime == time)
        }
    }

    @Test func choosingTwoDifferentAutumnDaysRequiresTwoIndependentDecisions() async throws {
        try await withPlanningFixture { f in
            let model = MovieNightPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
                makeAuthority: { f.planningAuthority() }, now: { self.now })
            let other = MovieNightPollDay(year: 2026, month: 10, day: 25)
            model.tap(autumn)
            model.tap(other)
            let before = model.draft
            model.openSharedTime()
            model.updateTime(time)
            model.commitTime()
            let first = try #require(model.timeSession?.issue)
            #expect(first.day == other && model.draft == before)
            model.choose(.first, for: first)
            model.commitTime()
            let second = try #require(model.timeSession?.issue)
            #expect(second.day == autumn && model.draft == before)
            model.choose(.last, for: second)
            model.commitTime()
            #expect(model.draft.options.map(\.id) == before.options.map(\.id))
            #expect(model.draft.options.first?.occurrence == .first)
            #expect(model.draft.options.last?.occurrence == .last)
        }
    }
}
