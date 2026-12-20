#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Left holds a real Club -> Statistics handoff at the editor checkpoint.
/// Right uses the same stores and its own review, reservation and local sheet.
@MainActor
struct YearInReviewInterruptionWindowTests {
    @Test func aHeldClubEntryCannotAdoptOrDismissTheOtherWindowsPersonalShare() async throws {
        let fixture = try YearInReviewEntryFixture()
        defer { fixture.cleanup() }
        try await fixture.stores.prepare()
        let request = try fixture.request()
        try fixture.mountEditor()
        fixture.submit(request, holdSheet: true)
        try await fixture.waitForCheckpoint()
        let left = fixture.shell
        let pending = fixture.coordinator
        #expect(pending.hasPendingRequest && pending.isTransitioning)
        #expect(left.yearInReviewOpening == nil && pending.activeSessionID == fixture.editorID)

        let right = AppShellState()
        defer { right.endYearInReview() }
        let context = fixture.stores.movies.ratingWriteContext
        right.activate(context: context)
        let applied = right.apply(.statistics(.yearInReview(YearInReviewHistory.id(182))), context: context)
        try #require(applied)
        let opening = try #require(right.yearInReviewOpening)
        let mine = try await mount(opening, in: fixture)
        try await mine.openPersonalYear()
        let card = try mine.chooseHistoryCardExtras(.personal)
        let preview = try await mine.generateTestPreview(cardID: card)
        let action = try #require(mine.previewControls(cardID: card).sharing)
        let receiver = YearInReviewShareProbe()
        let route = YearInReviewShareRoute(navigation: right, opening: opening, handoff: receiver.handoff)
        #expect(route.owns(action.session, in: receiver.handoff))
        #expect(!route.owns(action.session, in: pending))
        let anchor = YearInReviewShareAnchor(handoff: receiver.handoff) { _ in
            route.owns(action.session, in: receiver.handoff)
        }
        action.session.start(action.ticket, anchor: anchor, handoff: receiver.handoff, presenter: receiver.presenter)
        let sheet = try await receiver.mounted()
        defer { sheet.events.didDismiss() }
        let lease = try #require(receiver.handoff.activeSessionID)
        #expect(pending.activeSessionID == fixture.editorID && fixture.dismissals == 0)
        #expect(left.yearInReviewOpening == nil)

        fixture.finishCheckpoint(true)
        try await dataSafetyEventually("Nur der Bewertungseditor darf das Schließen anfordern.") {
            fixture.dismissals == 1
        }
        #expect(left.yearInReviewOpening == nil && sheet.dismissCount == 0)
        pending.didDismiss(id: fixture.editorID)
        try #require(fixture.sheetOperation != nil)
        #expect(left.yearInReviewOpening == nil && receiver.handoff.activeSessionID == lease)
        fixture.dismissSheet()
        let fresh = try #require(left.yearInReviewOpening)
        let club = try await mount(fresh, in: fixture)
        let clubCard = try club.openDefaultHistoryCard(.club)
        let clubPreview = try await club.generateTestPreview(cardID: clubCard)
        let local = club.cardSession.preview.share
        let localRoute = YearInReviewShareRoute(navigation: left, opening: fresh, handoff: pending)
        #expect(localRoute.owns(local, in: pending))
        #expect(!localRoute.owns(action.session, in: pending))
        let localAnchor = YearInReviewShareAnchor(handoff: pending) { _ in true }
        local.start(action.ticket, anchor: localAnchor, handoff: pending, presenter: receiver.presenter)
        #expect(!local.busy && pending.activeSessionID == nil)
        #expect(club.cardPreview.result === clubPreview && receiver.factoryCount == 1)
        left.endYearInReview()
        #expect(receiver.handoff.activeSessionID == lease && sheet.dismissCount == 0)
        #expect(right.yearInReviewOpening === opening && mine.cardPreview.result === preview)
        let intact = sheet.item.read() == preview.png
        #expect(intact)
        sheet.events.didDismiss()
        #expect(receiver.handoff.activeSessionID == nil && pending.activeSessionID == nil)
    }

    private func mount(_ opening: YearInReviewOpening, in fixture: YearInReviewEntryFixture) async throws
        -> YearInReviewModel {
        let owner = opening.start(movies: fixture.stores.movies, users: fixture.stores.users, clock: fixture.clock)
        let model = try #require(owner)
        _ = try await model.finishedSnapshot()
        return model
    }
}
#endif
