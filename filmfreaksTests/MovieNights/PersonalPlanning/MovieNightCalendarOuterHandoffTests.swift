import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCalendarOuterHandoffTests {
    @Test func calendarSheetDefersNavigationUntilTheOuterDetailSheetActuallyDismisses() async throws {
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let history = calendarPresentationHistory()
        let probe = CalendarPresentationFactoryProbe()
        let handoff = AppRatingHandoffCoordinator()
        var parentCloseTokens: [UUID] = []
        var forwardedHandoff: AppRatingHandoffCoordinator?
        model.request(admission: admission, history: history, factory: probe.factory, handoff: handoff,
            now: { Date(timeIntervalSince1970: 1_900_000_000) }, finishHandoff: { token, coordinator in
                parentCloseTokens.append(token)
                forwardedHandoff = coordinator
            })
        let token = try #require(model.presentation?.id)
        model.editorDidAppear(token: token)
        var navigated = false
        handoff.request { navigated = true }
        try await dataSafetyEventually("Navigation did not request calendar dismissal") { model.presentation == nil }
        #expect(!navigated)

        model.didDismiss(token: token)
        #expect(!model.isBusy)
        #expect(parentCloseTokens == [token])
        #expect(forwardedHandoff === handoff)
        #expect(!navigated)
        #expect(handoff.activeSessionID == token)
        #expect(handoff.hasPendingRequest)
        model.didDismiss(token: token)
        #expect(parentCloseTokens == [token])
        #expect(!navigated)

        let outerDismissal = try #require(forwardedHandoff)
        outerDismissal.didDismiss(id: token)
        try await dataSafetyEventually("Actual outer dismissal did not release navigation") { navigated }
        #expect(handoff.activeSessionID == nil)
    }

    @Test func lateInnerOrOuterDismissalCannotReleaseANewerRegisteredHost() async throws {
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let history = calendarPresentationHistory()
        let probe = CalendarPresentationFactoryProbe()
        let handoff = AppRatingHandoffCoordinator()
        var deferredToken: UUID?
        model.request(admission: admission, history: history, factory: probe.factory, handoff: handoff,
            now: { Date(timeIntervalSince1970: 1_900_000_000) }, finishHandoff: { token, _ in deferredToken = token })
        let oldToken = try #require(model.presentation?.id)
        model.editorDidAppear(token: oldToken)
        var oldNavigation = false
        handoff.request { oldNavigation = true }
        try await dataSafetyEventually("Calendar did not begin closing") { model.presentation == nil }
        model.didDismiss(token: oldToken)
        #expect(deferredToken == oldToken)
        handoff.didDismiss(id: oldToken)
        try await dataSafetyEventually("Outer dismissal did not finish old navigation") { oldNavigation }

        let newToken = UUID()
        #expect(handoff.register(id: newToken, close: { true }, dismiss: {}))
        model.didDismiss(token: oldToken)
        handoff.didDismiss(id: oldToken)
        #expect(handoff.activeSessionID == newToken)
        #expect(!handoff.hasPendingRequest)
        handoff.didDismiss(id: newToken)
    }
}
