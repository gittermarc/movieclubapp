#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct CollectionExportShareWindowTests {
    @Test func aSettingsRoundTripRetiresOnlyItsOwnPresentationAndFile() async throws {
        try await CollectionExportShareRig.check { first in
            let second = try CollectionExportShareRig(first.stores)
            defer { second.close() }
            try await second.prepare(.csv(.semicolon))
            let owned = first.route.owns(first.opening, in: first.handoff)
            let borrowed = first.route.owns(second.opening, in: first.handoff)
            let foreignCoordinator = first.route.owns(first.opening, in: second.handoff)
            #expect(owned && !borrowed && !foreignCoordinator)
            second.opening.share.start(opening: first.opening, generation: first.opening.generation,
                                       anchor: first.anchor(), handoff: first.handoff, presenter: first.presenter)
            #expect(first.handoff.activeSessionID == nil && !first.opening.isConfirmed)

            // Both the second ticket and the first window can be valid separately.
            // A foreign anchor and its matching coordinator are still inadmissible.
            second.opening.share.start(opening: second.opening, generation: second.opening.generation,
                                       anchor: first.anchor(), handoff: first.handoff, presenter: first.presenter)
            #expect(first.handoff.activeSessionID == nil && second.handoff.activeSessionID == nil)
            #expect(!second.opening.isConfirmed && first.factories == 0 && second.factories == 0)

            first.tap()
            second.tap()
            let a = try await first.mounted()
            let b = try await second.mounted()
            let token = try #require(second.handoff.activeSessionID)
            let file = try #require(second.opening.file(generation: second.opening.generation))
            #expect(first.handoff.activeSessionID != token)
            first.shell.settingsPath = []
            first.shell.settingsPath = [.collectionExport]
            try await dataSafetyEventually("Die alte Öffnung muss ihren eigenen Dialog schließen.") {
                a.dismissals == 1
            }
            #expect(a.item.read() == nil && first.shell.collectionExport.opening == nil)
            a.remove()
            a.events.complete(.finished)
            let valid = b.item.read() == file.data
            #expect(valid && b.dismissals == 0)
            #expect(first.handoff.activeSessionID == nil && second.handoff.activeSessionID == token)
            second.shell.feedbackMessage = "Testhinweis"
            second.shell.feedbackMessage = nil
            #expect(b.item.read() == nil && second.shell.collectionExport.opening == nil)
            #expect(second.handoff.activeSessionID == token)
            b.remove()
        }
    }

    @Test func missingOccupiedHiddenAndReplacedHostsCannotMount() async throws {
        try await CollectionExportShareRig.check { rig in
            rig.start(anchor: nil)
            rig.occupied = true
            rig.tap()
            rig.occupied = false
            rig.visible = false
            rig.tap()
            rig.visible = true
            rig.foreground = false
            rig.tap()
            rig.foreground = true
            let foreign = AppRatingHandoffCoordinator()
            rig.start(anchor: CollectionExportShareAnchor(handoff: foreign, originID: rig.opening.id) { _ in true })
            #expect(rig.factories == 0 && rig.handoff.activeSessionID == nil)
            #expect(!rig.opening.isConfirmed && !rig.opening.share.busy)

            rig.duringFactory = { [weak rig] in rig?.sourceID = UUID() }
            rig.tap()
            try await dataSafetyEventually("Ein anderer Host darf nicht übernehmen.") {
                rig.handoff.activeSessionID == nil
            }
            #expect(rig.factories == 1 && rig.sheets.isEmpty)
            #expect(!rig.opening.isConfirmed)
        }
    }

    @Test func temporaryInactivityPreservesTheTransferButWindowLossIsPermanent() async throws {
        try await CollectionExportShareRig.check { rig in
            let anchor = rig.anchor()
            rig.start(anchor: anchor)
            let sheet = try await rig.mounted()
            let sessionID = try #require(rig.handoff.activeSessionID)
            rig.foreground = false
            let original = try #require(sheet.item.read())
            #expect(sheet.dismissals == 0 && rig.handoff.activeSessionID == sessionID)
            rig.foreground = true
            anchor.detach()
            anchor.detach()
            #expect(sheet.item.read() == nil && !original.isEmpty)
            try await dataSafetyEventually("Der Dialog muss genau einmal schließen.") { sheet.dismissals == 1 }
            #expect(rig.handoff.activeSessionID == sessionID)
            sheet.remove()
            rig.start(anchor: anchor)
            #expect(rig.factories == 1 && rig.handoff.activeSessionID == nil)
        }
    }

    @Test func anUnattachedHostCannotSupplyBytesAndOnlyItsDismissalReleasesTheReservation() async throws {
        try await CollectionExportShareRig.check { rig in
            rig.tap()
            let sheet = try await rig.mounted()
            let token = try #require(rig.handoff.activeSessionID)
            let provider = try sheet.provider()
            sheet.events.didDismiss()
            #expect(rig.handoff.activeSessionID == token && rig.opening.share.busy)
            sheet.isAttached = false
            try await CollectionExportShareRead(provider, type: sheet.item.typeIdentifier).expect(nil)
            #expect(rig.handoff.activeSessionID == token && rig.opening.share.busy)
            sheet.remove()
            #expect(rig.handoff.activeSessionID == nil && !rig.opening.share.busy)
        }
    }

    @Test func theInvokerMustStayVisibleThroughClippingAndRotation() throws {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        let host = UIViewController()
        host.loadViewIfNeeded()
        let root = try #require(host.viewIfLoaded)
        root.frame = CGRect(x: 0, y: 0, width: 744, height: 1133)
        let clip = UIView(frame: root.bounds)
        clip.clipsToBounds = true
        root.addSubview(clip)
        let button = CollectionExportShareSource(frame: CGRect(x: 80, y: 820, width: 530, height: 64))
        clip.addSubview(button)
        #expect(button.owningController === host)
        #expect(button.isVisible(in: root))
        clip.frame.size.height = 830
        #expect(!button.isVisible(in: root))
        root.frame.size = CGSize(width: 1133, height: 744)
        clip.frame = root.bounds
        #expect(!button.isVisible(in: root))
        button.frame = CGRect(x: 196, y: 470, width: 690, height: 84)
        #expect(button.isVisible(in: root))
        clip.isHidden = true
        #expect(!button.isVisible(in: root))
        clip.isHidden = false
        let handoff = AppRatingHandoffCoordinator()
        let anchor = CollectionExportShareAnchor(handoff: handoff) { _ in true }
        let losses = TestEventCounter()
        anchor.onLoss = { losses.increment() }
        button.anchor = anchor
        CollectionExportShareBackground.dismantleUIView(button, coordinator: Void())
        anchor.detach()
        #expect(losses.value == 1)
        #expect(!anchor.accepts(handoff, mounted: true))
    }

    @Test func isolatedUIKitBoundaryRefusesEvenAnAdmittedHostBeforeAskingForProviders() throws {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        let host = UIViewController()
        host.loadViewIfNeeded()
        let source = try #require(host.viewIfLoaded)
        let providers = TestEventCounter()
        let callbacks = TestEventCounter()
        let sheet = WindowActivitySheet(
            source: source, host: host, providers: {
                providers.increment()
                return []
            }, mayPresent: { true },
            complete: { _ in callbacks.increment() }, didDismiss: { callbacks.increment() }
        )
        let mounted = sheet.present()
        #expect(!mounted && !sheet.isAttached)
        #expect(host.presentedViewController == nil)
        #expect(providers.value == 0 && callbacks.value == 0)
    }
}
#endif
