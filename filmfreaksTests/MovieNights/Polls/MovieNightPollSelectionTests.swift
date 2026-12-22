import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollSelectionTests {
    private let start = Date(timeIntervalSince1970: 1_798_754_400) // 31 December 2026, 22:00 UTC
    private let early = MovieNightPollStartTime(hour: 19, minute: 0)
    private let exception = MovieNightPollStartTime(hour: 19, minute: 30)
    private let extra = MovieNightPollStartTime(hour: 20, minute: 15)

    @Test func browsingAndTogglingAcrossNewYearLeavesAnEmptyEditorUnprotected() async throws {
        try await withPlanningFixture { f in
            let model = makeModel(f)
            #expect(model.month == MovieNightPollDay(year: 2026, month: 12, day: 31))
            model.browse(january(1))
            #expect(!model.protectsDismissal && !model.hasChanges && !model.canSave)
            #expect(model.validationMessage == nil && model.message == nil)
            model.tap(january(8))
            let first = try #require(model.draft.options.first)
            #expect(model.protectsDismissal && !model.canSave)
            model.browse(.init(year: 2026, month: 12, day: 1))
            model.browse(january(1))
            #expect(model.draft.options == [first])
            model.tap(january(8))
            #expect(!model.protectsDismissal && model.draft.options.isEmpty)
            model.openSharedTime()
            model.updateTime(extra)
            #expect(model.protectsDismissal && !model.hasChanges)
            model.cancelTime()
            #expect(!model.protectsDismissal && model.draft.sharedTime == .standard)
            model.setSharedTime(early)
            #expect(model.protectsDismissal && model.hasChanges)
            model.setSharedTime(.standard)
            #expect(!model.hasChanges)
        }
    }

    @Test func threeFridaysDetachEvenAtEqualTimeAndRejoinOnlyByExplicitAction() async throws {
        try await withPlanningFixture { f in
            let model = makeModel(f)
            for day in [22, 8, 15] { model.tap(january(day)) }
            let original = model.draft.options
            #expect(original.map(\.day) == [january(8), january(15), january(22)])
            #expect(original.allSatisfy { $0.isShared && $0.time == .standard })
            let middle = try #require(original.first { $0.day == january(15) })
            model.openTime(middle.id)
            model.updateTime(exception)
            model.commitTime()
            model.setSharedTime(early)
            #expect(model.draft.options.map(\.time) == [early, exception, early])
            #expect(model.draft.options.map(\.isShared) == [true, false, true])
            model.openTime(middle.id)
            model.updateTime(early)
            model.commitTime()
            model.setSharedTime(.standard)
            #expect(model.draft.options.map(\.time) == [.standard, early, .standard])
            model.openTime(middle.id)
            model.useSharedTime()
            #expect(model.draft.options == original)
        }
    }

    @Test func multipleStartsAreTargetedAndCollisionOrCancellationPreservesTheDraft() async throws {
        try await withPlanningFixture { f in
            let model = makeModel(f)
            let day = january(15)
            model.tap(day)
            let id = try #require(model.draft.options.first?.id)
            model.tap(january(8))
            model.openTime(id)
            model.updateTime(extra)
            model.commitTime(adding: true)
            let full = model.draft
            #expect(full.counts[day] == 2 && full.options.count == 3)
            let added = try #require(full.options.last)
            #expect(added.id != id && !added.isShared && added.time == extra)
            let scrollTarget = model.tap(day)
            #expect(scrollTarget == id && model.draft == full)
            model.setSharedTime(extra)
            #expect(model.correction?.issue?.day == day && model.draft == full)
            model.correct(day)
            model.updateTime(exception)
            model.cancelTime()
            #expect(model.draft == full)
            model.openTime(added.id)
            model.useSharedTime()
            #expect(model.timeSession?.issue?.day == day && model.draft == full)
            model.updateTime(.standard)
            model.commitTime()
            #expect(model.timeSession?.issue?.day == day && model.draft == full)
            model.cancelTime()
            model.remove(added.id)
            #expect(model.draft.counts[day] == 1 && model.draft.options.last?.id == id)
            model.tap(day)
            #expect(model.draft.counts[day] == nil && model.draft.options.count == 1)
        }
    }

    @Test func expiredDefaultTodayCanBeCorrectedWithoutChangingTomorrow() async throws {
        try await withPlanningFixture { f in
            let today = january(8)
            let instant = try today.at(.standard).resolved(in: "Europe/Berlin")
            let model = MovieNightPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
                makeAuthority: { f.planningAuthority() }, now: { instant })
            model.tap(january(7))
            #expect(model.draft.options.isEmpty && model.correction == nil)
            model.tap(january(9))
            let untouched = try #require(model.draft.options.first)
            model.tap(today)
            #expect(model.correction?.issue?.day == today && model.draft.options == [untouched])
            model.correct(today)
            model.updateTime(.init(hour: 20, minute: 1))
            model.commitTime()
            #expect(model.draft.options.first?.value.startDate == instant.addingTimeInterval(60))
            #expect(model.draft.options.last == untouched && model.draft.sharedTime == .standard)
        }
    }

    @Test func originalActivationMustSurviveOpeningAndSubmittingThePicker() async throws {
        try await withPlanningFixture { f in
            let model = makeModel(f)
            model.tap(january(8))
            let input = model.draft
            let id = try #require(input.options.first?.id)
            model.openTime(id)
            model.updateTime(early)
            f.activate("completion-other")
            f.activate(f.group)
            model.commitTime()
            model.remove(id)
            model.setSharedTime(extra)
            await model.save()
            #expect(!model.isCurrent && model.draft == input && model.timeSession?.time == early)
            #expect(model.protectsDismissal && model.submission == nil)
            model.cancelTime()
            #expect(model.draft == input && model.timeSession == nil)
        }
    }

    private func makeModel(_ f: CompletionWorkflowFixture) -> MovieNightPollCreateModel {
        MovieNightPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
            makeAuthority: { f.planningAuthority() }, now: { self.start })
    }

    private func january(_ day: Int) -> MovieNightPollDay {
        MovieNightPollDay(year: 2027, month: 1, day: day)
    }
}
