#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
import UIKit
import UniformTypeIdentifiers
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct CollectionExportSaveTests {
    private typealias JSON = CollectionExportSaveDocument<CollectionExportSaveJSON>
    private typealias CSV = CollectionExportSaveDocument<CollectionExportSaveCSV>

    @Test func theDocumentUsesTheReviewedJSONAndOneExtension() async throws {
        try await CollectionExportShareRig.check { rig in
            let sheet = try await save(rig)
            let item = sheet.item
            let file = try #require(rig.opening.file(generation: rig.opening.generation))
            let document = try #require(JSON(item))
            #expect(CSV(item) == nil)
            #expect(document.defaultName == "TMC-Sammlung-20260930-120000Z")
            #expect(CollectionExportSaveJSON.contentType == UTType.json)
            let bytes = try document.contents()
            let repeated = try document.contents()
            let exact = bytes == file.data && repeated == bytes
            #expect(exact && rig.writes.value == 1)
            sheet.events.complete(item.checkedResult(.finished))
            let denied = try? document.contents()
            #expect(denied == nil && rig.opening.share.busy)
            sheet.remove()
            #expect(rig.opening.share.outcome == .finished && rig.opening.preview == nil)
        }
    }

    @Test func bothDialectsRetainTheExactPreparedCSV() async throws {
        for separator in [CollectionExportCSVSeparator.semicolon, .comma] {
            try await CollectionExportShareRig.check(format: .csv(separator)) { rig in
                let sheet = try await save(rig)
                let file = try #require(rig.opening.file(generation: rig.opening.generation))
                let document = try #require(CSV(sheet.item))
                #expect(JSON(sheet.item) == nil)
                #expect(CollectionExportSaveCSV.contentType == UTType.commaSeparatedText)
                #expect(document.defaultName + ".csv" == sheet.item.filename)
                let bytes = try document.contents()
                let exact = bytes == file.data
                #expect(exact && file.separator == separator && rig.writes.value == 1)
                sheet.events.complete(sheet.item.checkedResult(.finished))
                sheet.remove()
                #expect(rig.opening.share.outcome == .finished)
            }
        }
    }

    @Test func anEmptyAcknowledgementAndCancellationKeepTheSamePreparation() async throws {
        try await CollectionExportShareRig.check { rig in
            let token = rig.opening.generation
            let first = try await save(rig)
            let stale = try #require(JSON(first.item))
            first.events.complete(first.item.checkedResult(.finished))
            first.remove()
            #expect(rig.opening.share.outcome == .failed && rig.opening.generation == token)
            let second = try await save(rig, index: 1)
            let document = try #require(JSON(second.item))
            _ = try document.contents()
            second.remove()
            second.events.complete(second.item.checkedResult(.cancelled))
            #expect(rig.opening.share.outcome == .cancelled && rig.opening.preview != nil)
            let third = try await save(rig, index: 2)
            let old = try? stale.contents()
            let cancelled = try? document.contents()
            #expect(old == nil && cancelled == nil && rig.writes.value == 1)
            let current = try #require(JSON(third.item))
            _ = try current.contents()
            third.events.complete(third.item.checkedResult(.finished))
            third.remove()
            #expect(rig.opening.share.outcome == .finished && rig.opening.generation != token)
        }
    }

    @Test func profileRoundTripRevokesEvenAPreviouslyReadableDocument() async throws {
        try await CollectionExportShareRig.check { rig in
            let sheet = try await save(rig)
            let document = try #require(JSON(sheet.item))
            _ = try document.contents()
            rig.stores.users.selectedUser = YearInReviewHistory.b
            rig.stores.users.selectedUser = YearInReviewHistory.a
            let denied = try? document.contents()
            #expect(denied == nil && rig.opening.preview == nil)
            try await dataSafetyEventually("Die Sperre muss den eigenen Dialog schließen.") {
                sheet.dismissals == 1
            }
            sheet.remove()
            sheet.events.complete(.finished)
            #expect(rig.opening.share.outcome == nil && rig.handoff.activeSessionID == nil)
        }
    }

    @Test func theSystemExporterStaysUnavailableInAnIsolatedHost() async throws {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        try await CollectionExportShareRig.check { rig in
            let local = try await save(rig)
            let panel = CollectionExportSavePanel()
            let host = UIViewController()
            let system = CollectionExportSaveSheet(panel: panel, host: host, item: local.item, events: local.events)
            let attached = panel.attach(system)
            let presented = system.present()
            #expect(!attached && !presented && !system.isAttached && !panel.showing)
            #expect(panel.sheet == nil && host.presentedViewController == nil)
            system.complete(.finished)
            #expect(rig.opening.share.busy && rig.opening.share.outcome == nil)
            local.remove()
        }
    }

    private func save(_ rig: CollectionExportShareRig, index: Int = 0) async throws -> CollectionExportShareSheet {
        let panel = CollectionExportSavePanel()
        rig.opening.share.start(opening: rig.opening, generation: rig.opening.generation,
                                anchor: rig.anchor(), handoff: rig.handoff,
                                presenter: rig.presenter.forSaving(in: panel))
        let result = try await rig.mounted(index)
        try #require(panel.sheet == nil && !panel.showing)
        return result
    }
}
#endif
