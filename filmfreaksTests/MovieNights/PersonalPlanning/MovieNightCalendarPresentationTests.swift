import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCalendarPresentationTests {
    private let savedAt = Date(timeIntervalSince1970: 1_900_000_000)

    @Test func doubleTapOpensOneEditorAndRetainsItUntilActualDismissal() throws {
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let history = calendarPresentationHistory()
        let probe = CalendarPresentationFactoryProbe()
        var ownership: [Bool] = []
        model.request(admission: admission, history: history, factory: probe.factory, handoff: nil,
            now: { self.savedAt }, ownership: { ownership.append($0) })
        let token = try #require(model.presentation?.id)
        model.editorDidAppear(token: token)
        #expect(probe.drafts == [MovieNightCalendarDraft(source: admission.source)])
        #expect(probe.latestSession != nil)

        model.request(admission: try CalendarPresentationAdmission(), history: history,
            factory: probe.factory, handoff: nil, now: { self.savedAt })
        #expect(probe.tokens == [token])
        probe.report(.cancelled, for: token)
        #expect(model.presentation == nil)
        #expect(model.isBusy)
        #expect(model.dismissalToken == token)
        #expect(probe.latestSession != nil)
        #expect(ownership == [true])
        model.didDismiss(token: UUID())
        #expect(model.isBusy)
        model.didDismiss(token: token)
        #expect(!model.isBusy)
        #expect(probe.latestSession == nil)
        #expect(ownership == [true, false])
        #expect(try history.latest(for: admission.key) == nil)
    }

    @Test func savedResultRecordsOriginalSourceAndTimestampExactlyOnce() throws {
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let history = calendarPresentationHistory()
        let probe = CalendarPresentationFactoryProbe()
        model.observeHistory(key: admission.key, store: history)
        model.request(admission: admission, history: history, factory: probe.factory,
            handoff: nil, now: { self.savedAt })
        let token = try #require(model.presentation?.id)
        model.editorDidAppear(token: token)
        #expect(try history.latest(for: admission.key) == nil)
        probe.report(.saved, for: token)
        let record = try #require(try history.latest(for: admission.key))
        #expect(record.source == admission.source)
        #expect(record.savedAt == savedAt)
        #expect(model.latest == record)
        #expect(model.feedback == "Persönliche Kalenderkopie gespeichert.")
        #expect(model.presentation == nil)
        #expect(model.isBusy)
        probe.report(.saved, for: token)
        probe.report(.cancelled, for: token)
        #expect(history.revision == 1)
        #expect(model.feedback == "Persönliche Kalenderkopie gespeichert.")
        model.didDismiss(token: token)
        #expect(!model.isBusy)
    }

    @Test func wrongCallbackTokenCannotCloseEditorOrCreateHistory() throws {
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let history = calendarPresentationHistory()
        let probe = CalendarPresentationFactoryProbe()
        model.request(admission: admission, history: history, factory: probe.factory,
            handoff: nil, now: { self.savedAt })
        let token = try #require(model.presentation?.id)
        model.editorDidAppear(token: token)
        probe.report(.saved, for: token, reportedToken: UUID())
        #expect(model.presentation?.id == token)
        #expect(try history.latest(for: admission.key) == nil)
        probe.report(.saved, for: token)
        #expect(try history.latest(for: admission.key)?.savedAt == savedAt)
        model.didDismiss(token: token)
    }

    @Test func sourceRetirementClosesButStillRecordsAnActuallyReportedOriginalSave() throws {
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let history = calendarPresentationHistory()
        let probe = CalendarPresentationFactoryProbe()
        model.request(admission: admission, history: history, factory: probe.factory,
            handoff: nil, now: { self.savedAt })
        let token = try #require(model.presentation?.id)
        model.editorDidAppear(token: token)
        admission.invalidate()
        #expect(model.presentation == nil)
        #expect(model.isBusy)
        #expect(probe.latestSession != nil)
        probe.report(.saved, for: token)
        #expect(try history.latest(for: admission.key)?.source == admission.source)
        #expect(model.feedback == nil)
        model.didDismiss(token: token)
    }

    @Test func lateOldDelegateCannotCloseANewEditorOrShowItsSuccessInAnotherProfile() throws {
        let model = MovieNightCalendarPresentationModel()
        let oldAdmission = try CalendarPresentationAdmission()
        let newAdmission = try CalendarPresentationAdmission()
        let history = calendarPresentationHistory()
        let probe = CalendarPresentationFactoryProbe()
        model.request(admission: oldAdmission, history: history, factory: probe.factory,
            handoff: nil, now: { self.savedAt })
        let oldToken = try #require(model.presentation?.id)
        model.editorDidAppear(token: oldToken)
        model.invalidate()
        model.didDismiss(token: oldToken)
        model.observeHistory(key: newAdmission.key, store: history)
        model.request(admission: newAdmission, history: history, factory: probe.factory,
            handoff: nil, now: { self.savedAt })
        let newToken = try #require(model.presentation?.id)
        model.editorDidAppear(token: newToken)

        probe.report(.saved, for: oldToken)
        #expect(model.presentation?.id == newToken)
        #expect(model.feedback == nil)
        #expect(model.latest == nil)
        #expect(try history.latest(for: oldAdmission.key)?.source == oldAdmission.source)
        #expect(try history.latest(for: newAdmission.key) == nil)
        model.didDismiss(token: oldToken)
        #expect(model.isBusy)
        #expect(model.presentation?.id == newToken)
        probe.report(.cancelled, for: newToken)
        model.didDismiss(token: newToken)
    }

    @Test func localFailureAfterExternalSaveReportsBothResultsWithoutClaimingUndo() throws {
        let model = MovieNightCalendarPresentationModel()
        let admission = try CalendarPresentationAdmission()
        let history = MovieNightCalendarHistoryStore(persistence: CalendarPresentationFailingPersistence())
        let probe = CalendarPresentationFactoryProbe()
        model.request(admission: admission, history: history, factory: probe.factory,
            handoff: nil, now: { self.savedAt })
        let token = try #require(model.presentation?.id)
        model.editorDidAppear(token: token)
        probe.report(.saved, for: token)
        #expect(model.feedback?.contains("Im Kalender gespeichert.") == true)
        #expect(model.feedback?.contains("Übernahmehistorie konnte nicht bestätigt werden") == true)
        #expect(model.feedback?.contains("nicht rückgängig gemacht") == true)
        #expect(try history.latest(for: admission.key) == nil)
        model.didDismiss(token: token)
    }
}
