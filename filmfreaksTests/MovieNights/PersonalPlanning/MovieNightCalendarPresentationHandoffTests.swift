import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCalendarPresentationHandoffTests {
    @Test func calendarWaitsForRatingCheckpointAndTheActualRatingSheetDismissal() async throws {
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let history = calendarPresentationHistory()
        let probe = CalendarPresentationFactoryProbe()
        let handoff = AppRatingHandoffCoordinator()
        let ratingToken = UUID()
        var closeCalls = 0
        var dismissCalls = 0
        #expect(handoff.register(id: ratingToken, close: { closeCalls += 1; return true },
            dismiss: { dismissCalls += 1 }))
        model.request(admission: admission, history: history, factory: probe.factory,
            handoff: handoff, now: { Date(timeIntervalSince1970: 1_900_000_000) })
        try await dataSafetyEventually("Rating checkpoint did not request dismissal") { dismissCalls == 1 }
        #expect(closeCalls == 1)
        #expect(probe.tokens.isEmpty)
        #expect(model.presentation == nil)
        #expect(model.isBusy)
        handoff.didDismiss(id: UUID())
        #expect(probe.tokens.isEmpty)
        handoff.didDismiss(id: ratingToken)
        let calendarToken = try #require(model.presentation?.id)
        model.editorDidAppear(token: calendarToken)
        #expect(probe.tokens == [calendarToken])
        #expect(handoff.activeSessionID == calendarToken)
        probe.report(.cancelled, for: calendarToken)
        model.didDismiss(token: calendarToken)
        #expect(handoff.activeSessionID == nil)
    }

    @Test func navigationFromAnOpenCalendarWaitsForItsActualSheetDismissal() async throws {
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let history = calendarPresentationHistory()
        let probe = CalendarPresentationFactoryProbe()
        let handoff = AppRatingHandoffCoordinator()
        model.request(admission: admission, history: history, factory: probe.factory,
            handoff: handoff, now: { Date(timeIntervalSince1970: 1_900_000_000) })
        let token = try #require(model.presentation?.id)
        model.editorDidAppear(token: token)
        var navigated = false
        handoff.request { navigated = true }
        try await dataSafetyEventually("Calendar handoff did not close the editor") { model.presentation == nil }
        #expect(!navigated)
        #expect(model.isBusy)
        #expect(probe.latestSession != nil)
        #expect(!admission.isCurrent)
        model.didDismiss(token: UUID())
        #expect(!navigated)
        model.didDismiss(token: token)
        #expect(navigated)
        #expect(!model.isBusy)
        #expect(probe.latestSession == nil)
    }

    @Test func retirementBeforeSheetAppearsDoesNotAwaitAnImpossibleDismissal() throws {
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let history = calendarPresentationHistory()
        let probe = CalendarPresentationFactoryProbe()
        var ownership: [Bool] = []
        model.request(admission: admission, history: history, factory: probe.factory, handoff: nil,
            now: { Date(timeIntervalSince1970: 1_900_000_000) }, ownership: { ownership.append($0) })
        let oldToken = try #require(model.presentation?.id)
        admission.invalidate()
        #expect(model.presentation == nil)
        #expect(!model.isBusy)
        #expect(probe.latestSession == nil)
        #expect(ownership == [true, false])
        let next = try CalendarPresentationAdmission()
        model.request(admission: next, history: history, factory: probe.factory, handoff: nil,
            now: { Date(timeIntervalSince1970: 1_900_000_000) })
        let currentToken = try #require(model.presentation?.id)
        model.editorDidAppear(token: currentToken)
        model.editorDidAppear(token: oldToken)
        #expect(model.presentation?.id == currentToken)
        probe.report(.saved, for: oldToken)
        #expect(model.presentation?.id == currentToken)
        #expect(model.feedback == nil)
        #expect(try history.latest(for: admission.key)?.source == admission.source)
        probe.report(.cancelled, for: currentToken)
        model.didDismiss(token: currentToken)
    }
}
