import Foundation
import Testing
@testable import filmfreaks

/// The injected editor reports the system result. The inner editor and the
/// enclosing calendar detail each have their own dismissal boundary.
@MainActor
struct ReminderCalendarHandoffTests {
    @Test(arguments: [MovieNightCalendarEditorResult.cancelled, .saved])
    func personalTapWaitsForCalendarAndDetail(_ result: MovieNightCalendarEditorResult) async throws {
        try await withReminderJourney { f in
            try await exercise(result, in: f)
        }
    }

    private func exercise(_ result: MovieNightCalendarEditorResult, in f: ReminderJourneyFixture) async throws {
        let key = MovieNightCalendarHistoryKey(groupID: f.group, memberID: f.member.id, eventID: f.event.id)
        let file = MovieNightCalendarFileHistoryPersistence(rootURL: f.resources.rootURL)
        let history = MovieNightCalendarHistoryStore(persistence: file)
        let receipts = try f.owner.openingReceipts.snapshot()
        let choices = try f.owner.preferences.snapshot()
        let access = try MovieNightCalendarReadLease(expectedEvent: f.event, context: f.movies.ratingWriteContext,
            memberID: f.member.id, movies: f.movies, users: f.users, nights: f.nights, groups: f.groups,
            now: { f.now })
        let model = MovieNightCalendarPresentationModel()
        let probe = CalendarPresentationFactoryProbe()
        let handoff = AppRatingHandoffCoordinator()
        f.inbox.handoffs.register(windowID: f.windowID, coordinator: handoff)
        var outerToken: UUID?
        model.request(admission: access, history: history, factory: probe.factory, handoff: handoff,
            now: { f.now }, finishHandoff: { token, coordinator in
                #expect(coordinator === handoff)
                outerToken = token
            })
        let token = try #require(model.presentation?.id)
        model.editorDidAppear(token: token)
        #expect(probe.drafts == [MovieNightCalendarDraft(source: access.source)])
        try f.tap()
        let route = try ReminderPushHandoff(f)
        try await dataSafetyEventually("Der Tap muss das Ende des Kalenderdialogs anfordern.") {
            model.presentation == nil
        }
        #expect(model.isBusy && route.starts == 0 && outerToken == nil)
        probe.report(result, for: token)
        model.didDismiss(token: token)
        #expect(outerToken == token && handoff.activeSessionID == token)
        #expect(route.starts == 0 && f.opened.isEmpty && f.inbox.pendingCount == 1)

        let reader = MovieNightCalendarHistoryStore(persistence: MovieNightCalendarFileHistoryPersistence(
            rootURL: f.resources.rootURL))
        let record = try reader.latest(for: key)
        if result == .saved {
            #expect(record?.source == access.source)
            #expect(record?.savedAt == f.now)
        } else {
            #expect(record == nil)
        }
        let currentReceipts = try f.owner.openingReceipts.snapshot()
        let currentChoices = try f.owner.preferences.snapshot()
        #expect(currentReceipts == receipts)
        #expect(currentChoices == choices)
        let confirmedDismissal = try #require(outerToken)
        handoff.didDismiss(id: confirmedDismissal)
        try await route.verifySingleOpening(in: f)
    }
}
