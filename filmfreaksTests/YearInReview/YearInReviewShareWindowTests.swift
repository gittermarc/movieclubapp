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
        let setup = try YearInReviewModelSetup()
        try await setup.withSharePreview { first, card, a in
            let other = setup.owner()
            defer { other.close() }
            other.start()
            _ = try await other.finishedSnapshot()
            try await other.openPersonalYear()
            let next = try other.openDefaultHistoryCard(.personal)
            let mine = try await other.generateTestPreview(cardID: next)
            let b = YearInReviewShareProbe()
            let action = try #require(first.previewControls(cardID: card).sharing)
            other.cardSession.preview.share.start(action.ticket, anchor: b.anchor(), handoff: b.handoff,
                                                  presenter: b.presenter)
            #expect(b.handoff.activeSessionID == nil)
            a.tap(first, cardID: card)
            b.tap(other, cardID: next)
            let club = try await a.mounted()
            let profile = try await b.mounted()
            #expect(a.handoff.activeSessionID != b.handoff.activeSessionID)
            first.close()
            try await dataSafetyEventually("Nur das erste Fenster muss schließen.") { club.dismissCount == 1 }
            #expect(club.item.read() == nil)
            club.events.didDismiss()
            let match = profile.item.read() == mine.png
            #expect(match && profile.dismissCount == 0)
            #expect(b.handoff.activeSessionID != nil && a.handoff.activeSessionID == nil)
            profile.events.didDismiss()
            #expect(b.handoff.activeSessionID == nil)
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
