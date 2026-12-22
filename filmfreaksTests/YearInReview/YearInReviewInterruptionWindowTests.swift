#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Left holds a real Club -> Statistics handoff at the editor checkpoint.
/// Right uses the same stores and its own review, reservation and local sheet.
@MainActor
struct YearInReviewInterruptionWindowTests {
    @Test func aHeldClubEntryCannotAdoptOrDismissTheOtherWindowsPersonalShare() async throws {
        try await checkInterruptedWindows(rightGeometry: .card)
    }

    @Test func aHeldClubEntryStartsWithACardEvenBesideAMountedPersonalStory() async throws {
        try await checkInterruptedWindows(rightGeometry: .story)
    }

    private func checkInterruptedWindows(rightGeometry: YearInReviewCardGeometry) async throws {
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
        #expect(mine.cardGeometry == .card)
        if rightGeometry == .story { mine.setCardGeometry(.story, cardID: card) }
        let preview = try await mine.generateTestPreview(cardID: card)
        let action = try #require(mine.previewControls(cardID: card).sharing)
        #expect(preview.geometry == rightGeometry && action.ticket.geometry == rightGeometry)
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
        let provider = try sheet.pngProvider()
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
        #expect(club.cardGeometry == .card)
        let clubPreview = try await club.generateTestPreview(cardID: clubCard)
        #expect(clubPreview.geometry == .card && mine.cardGeometry == rightGeometry)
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
        // A mounted activity may temporarily take focus away from the same
        // scene. A real tab change below must retire the original grant.
        mine.setStoryBackgrounded(true)
        let payload = await YearInReviewShareProbe.pullPNG(provider)
        let matchesRightOnly = payload == preview.png && payload != clubPreview.png
        #expect(matchesRightOnly)
        mine.setStoryBackgrounded(false)
        let intact = sheet.item.read() == preview.png
        #expect(intact)
        if rightGeometry == .story {
            right.selectedTab = .club
            #expect(!route.owns(action.session, in: receiver.handoff))
            right.selectedTab = .stats
            #expect(right.yearInReviewOpening === opening && mine.cardID == nil)
            let denied = await YearInReviewShareProbe.pullPNG(provider)
            #expect(denied == nil && action.ticket.current(in: action.session) == nil)
            try await dataSafetyEventually("Die alte Story muss nach dem Tabwechsel schließen.") {
                sheet.dismissCount == 1
            }
            #expect(receiver.handoff.activeSessionID == lease)
        }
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
