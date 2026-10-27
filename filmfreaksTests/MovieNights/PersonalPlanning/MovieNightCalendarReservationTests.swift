import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCalendarReservationTests {
    @Test func immediateGlobalNavigationWaitsForTheReservedUnopenedCalendarToClose() async throws {
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let probe = CalendarPresentationFactoryProbe()
        let handoff = AppRatingHandoffCoordinator()
        model.request(admission: admission, history: calendarPresentationHistory(), factory: probe.factory,
            handoff: handoff, now: { Date(timeIntervalSince1970: 1_900_000_000) })
        let token = try #require(model.presentation?.id)
        #expect(handoff.activeSessionID == token)
        var navigated = false
        handoff.request { navigated = true }
        #expect(!navigated)
        #expect(model.isBusy)

        try await dataSafetyEventually("Unopened calendar reservation did not release navigation") { navigated }
        #expect(model.presentation == nil)
        #expect(!model.isBusy)
        #expect(!admission.isCurrent)
        #expect(probe.latestSession == nil)
        #expect(handoff.activeSessionID == nil)
        model.editorDidMount(token: token)
        #expect(handoff.activeSessionID == nil)
    }

    @Test func mountedCalendarCannotBeReleasedByCancelUnpresentedOrBeforeActualDismissal() async throws {
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let probe = CalendarPresentationFactoryProbe()
        let handoff = AppRatingHandoffCoordinator()
        model.request(admission: admission, history: calendarPresentationHistory(), factory: probe.factory,
            handoff: handoff, now: { Date(timeIntervalSince1970: 1_900_000_000) })
        let token = try #require(model.presentation?.id)
        model.editorDidMount(token: token)
        handoff.cancelUnpresented(id: token)
        #expect(handoff.activeSessionID == token)
        var navigated = false
        handoff.request { navigated = true }
        #expect(!navigated)
        try await dataSafetyEventually("Mounted calendar did not request closure") { model.presentation == nil }
        handoff.cancelUnpresented(id: token)
        #expect(!navigated)
        #expect(model.isBusy)
        #expect(handoff.activeSessionID == token)
        #expect(probe.latestSession != nil)

        model.didDismiss(token: token)
        try await dataSafetyEventually("Actual mounted calendar dismissal did not release navigation") { navigated }
        #expect(!model.isBusy)
        #expect(handoff.activeSessionID == nil)
        #expect(probe.latestSession == nil)
    }

    @Test func unopenedInnerCalendarStillWaitsForTheExistingOuterDetailSheetToDismiss() async throws {
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let probe = CalendarPresentationFactoryProbe()
        let handoff = AppRatingHandoffCoordinator()
        var outerCloseToken: UUID?
        var outerCoordinator: AppRatingHandoffCoordinator?
        model.request(admission: admission, history: calendarPresentationHistory(), factory: probe.factory,
            handoff: handoff, now: { Date(timeIntervalSince1970: 1_900_000_000) },
            finishHandoff: { token, coordinator in outerCloseToken = token; outerCoordinator = coordinator })
        let token = try #require(model.presentation?.id)
        var navigated = false
        handoff.request { navigated = true }
        #expect(!navigated)
        try await dataSafetyEventually("Unopened editor did not request outer detail closure") { outerCloseToken != nil }
        #expect(outerCloseToken == token)
        #expect(outerCoordinator === handoff)
        #expect(model.presentation == nil)
        #expect(!model.isBusy)
        #expect(probe.latestSession == nil)
        #expect(!navigated)
        #expect(handoff.activeSessionID == token)
        model.didDismiss(token: token)
        #expect(!navigated)

        let coordinator = try #require(outerCoordinator)
        coordinator.didDismiss(id: token)
        try await dataSafetyEventually("Actual outer detail dismissal did not release navigation") { navigated }
        #expect(handoff.activeSessionID == nil)
    }
}
