#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
struct YearInReviewShareWindowTests {
    @Test func separateWindowsCannotBorrowAPreviewOrCloseEachOther() async throws {
        try await checkWindows(clubGeometry: .card, personalGeometry: .card)
    }

    @Test func separateWindowsMayOfferDifferentFormatsOfTheSameYearConcurrently() async throws {
        try await checkWindows(clubGeometry: .story, personalGeometry: .card)
        try await checkWindows(clubGeometry: .card, personalGeometry: .story)
    }

    private func checkWindows(clubGeometry: YearInReviewCardGeometry,
                              personalGeometry: YearInReviewCardGeometry) async throws {
        let setup = try YearInReviewModelSetup()
        try await setup.withSharePreview(geometry: clubGeometry) { first, card, a in
            let other = setup.owner()
            defer { other.close() }
            other.start()
            _ = try await other.finishedSnapshot()
            try await other.openPersonalYear()
            let next = try other.openDefaultHistoryCard(.personal)
            #expect(other.cardGeometry == .card)
            if personalGeometry == .story { other.setCardGeometry(.story, cardID: next) }
            let mine = try await other.generateTestPreview(cardID: next)
            let b = YearInReviewShareProbe()
            let action = try #require(first.previewControls(cardID: card).sharing)
            let visible = try #require(first.cardPreview.result)
            let personal = try #require(other.previewControls(cardID: next).sharing)
            #expect(action.ticket.geometry == clubGeometry && visible.geometry == clubGeometry)
            #expect(personal.ticket.geometry == personalGeometry && mine.geometry == personalGeometry)
            other.cardSession.preview.share.start(action.ticket, anchor: b.anchor(), handoff: b.handoff,
                                                  presenter: b.presenter)
            #expect(b.handoff.activeSessionID == nil)
            a.tap(first, cardID: card)
            b.tap(other, cardID: next)
            let club = try await a.mounted()
            let profile = try await b.mounted()
            let clubProvider = try club.pngProvider()
            let personalProvider = try profile.pngProvider()
            #expect(clubProvider.suggestedName == personalProvider.suggestedName)
            let firstRead = await YearInReviewShareProbe.pullPNG(clubProvider)
            let sameClub = firstRead == visible.png && firstRead != mine.png
            #expect(sameClub)
            #expect(a.handoff.activeSessionID != b.handoff.activeSessionID)
            first.close()
            try await dataSafetyEventually("Nur das erste Fenster muss schließen.") { club.dismissCount == 1 }
            #expect(club.item.read() == nil)
            club.events.didDismiss()
            let stale = await YearInReviewShareProbe.pullPNG(clubProvider)
            let secondRead = await YearInReviewShareProbe.pullPNG(personalProvider)
            let samePersonal = secondRead == mine.png
            #expect(stale == nil && samePersonal)
            #expect(personal.ticket.current(in: personal.session) === mine)
            let match = profile.item.read() == mine.png
            #expect(match && profile.dismissCount == 0)
            #expect(b.handoff.activeSessionID != nil && a.handoff.activeSessionID == nil)
            profile.events.didDismiss()
            #expect(b.handoff.activeSessionID == nil)
        }
    }

    @Test func aStoryKeepsItsPreviewAndItsOnlyProviderAcrossButtonResize() async throws {
        let setup = try YearInReviewModelSetup()
        try await setup.withSharePreview(geometry: .story) { model, id, probe in
            let host = UIViewController()
            host.loadViewIfNeeded()
            let viewport = try #require(host.viewIfLoaded)
            viewport.frame = CGRect(x: 0, y: 0, width: 744, height: 1133)
            let source = YearInReviewShareSource(frame: CGRect(x: 80, y: 720, width: 510, height: 64))
            viewport.addSubview(source)
            let anchor = YearInReviewShareAnchor(handoff: probe.handoff) { mounted in
                source.owningController === host && (mounted || source.isVisible(in: viewport))
            }
            source.anchor = anchor
            let visible = try #require(model.cardPreview.result)
            let render = try #require(model.cardSession.preview.request)
            let action = try #require(model.previewControls(cardID: id).sharing)
            action.session.start(action.ticket, anchor: anchor, handoff: probe.handoff, presenter: probe.presenter)
            let sheet = try await probe.mounted()
            defer { sheet.events.didDismiss() }
            let provider = try sheet.pngProvider()
            viewport.frame = CGRect(x: 0, y: 0, width: 320, height: 640)
            #expect(!source.isVisible(in: viewport))
            source.frame = CGRect(x: 15, y: 530, width: 290, height: 80)
            #expect(source.isVisible(in: viewport))
            let bytes = await YearInReviewShareProbe.pullPNG(provider)
            let same = bytes == visible.png
            #expect(same && model.cardSession.preview.request == render)
            #expect(model.cardPreview.result === visible && model.cardGeometry == .story)
            #expect(model.previewTask == nil && probe.factoryCount == 1 && sheet.dismissCount == 0)
            YearInReviewShareBackground.dismantleUIView(source, coordinator: Void())
            let denied = await YearInReviewShareProbe.pullPNG(provider)
            #expect(denied == nil && action.session.busy)
            try await dataSafetyEventually("Die abgelöste Taste muss die eigene Freigabe schließen.") {
                sheet.dismissCount == 1
            }
        }
    }

    @Test func rotationUsesCurrentButtonBoundsAndRemovalPermanentlyRetiresTheAnchor() throws {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        let host = UIViewController()
        host.loadViewIfNeeded()
        let viewport = try #require(host.viewIfLoaded)
        viewport.frame = CGRect(x: 0, y: 0, width: 744, height: 1133)
        // No real window, scene discovery or system presentation in a test.
        let source = YearInReviewShareSource(frame: CGRect(x: 80, y: 720, width: 510, height: 64))
        viewport.addSubview(source)
        #expect(source.owningController === host)
        let initial = source.bounds
        #expect(source.isVisible(in: viewport))
        viewport.frame = CGRect(x: 0, y: 0, width: 1133, height: 744)
        #expect(!source.isVisible(in: viewport))
        source.frame = CGRect(x: 300, y: 490, width: 533, height: 76)
        #expect(source.bounds != initial)
        #expect(source.isVisible(in: viewport))
        source.isHidden = true
        #expect(!source.isVisible(in: viewport))
        source.isHidden = false
        let handoff = AppRatingHandoffCoordinator()
        let anchor = YearInReviewShareAnchor(handoff: handoff) { _ in true }
        source.anchor = anchor
        #expect(anchor.accepts(handoff, mounted: true))
        YearInReviewShareBackground.dismantleUIView(source, coordinator: Void())
        source.removeFromSuperview()
        viewport.addSubview(source)
        #expect(!anchor.accepts(handoff, mounted: true))
    }
}
#endif
