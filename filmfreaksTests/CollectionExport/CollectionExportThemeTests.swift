#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct CollectionExportThemeTests {
    @Test func narrowReviewKeepsItsUnconfirmedDocumentAndFullActions() async throws {
        let fixture = try await CollectionExportRaceSetup()
        defer { try? fixture.stores.resources.dispose() }
        fixture.stores.movies.currentGroupName = "Die lange Filmnacht der Freundinnen und Freunde des Kinos"
        let writes = TestEventCounter()
        let writer = CollectionExportWriter { document, format, limit in
            writes.increment()
            return try await CollectionExportWriter.standard.encode(document, format, limit)
        }
        let opening = fixture.stores.openExport(writer: writer)
        defer { opening.close() }
        opening.configure(options: CollectionExportRevocation.sensitive, format: .csv(.comma),
                          generation: opening.generation)
        try await onPage(opening, size: .accessibility5) { host in
            try await host.checkActions(["export.full", "export.prepare"])
            #expect(writes.value == 0)
            opening.prepare(generation: opening.generation)
            await opening.task?.value
            let token = opening.generation
            let preview = try #require(opening.preview)
            let alive = opening.preparationLifetimeProbe()
            #expect(preview.ratingCount == 20 && preview.csvDataRows == 22)
            for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn, .filmNoir] {
                try await host.change(to: preset)
                try await host.checkActions(["export.edit"])
                #expect(opening.generation == token && opening.preview == preview)
                #expect(opening.options == CollectionExportRevocation.sensitive)
                #expect(!opening.isConfirmed && !opening.share.busy && opening.share.outcome == nil)
                #expect(opening.file(generation: token) == nil)
                #expect(writes.value == 1 && alive())
            }
        }
    }

    @Test func localJSONAndBothCSVDialectsAreByteIdenticalAcrossPresets() async throws {
        let fixture = try await CollectionExportRaceSetup()
        defer { try? fixture.stores.resources.dispose() }
        let opening = fixture.stores.openExport()
        defer { opening.close() }
        try await onPage(opening, size: .large) { host in
            for format in [CollectionExportFormat.json, .csv(.semicolon), .csv(.comma)] {
                var reference: Data?
                for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn, .filmNoir] {
                    try await host.change(to: preset)
                    opening.configure(options: CollectionExportRevocation.sensitive, format: format,
                                      generation: opening.generation)
                    opening.prepare(generation: opening.generation)
                    await opening.task?.value
                    let preview = try #require(opening.preview)
                    let token = opening.generation
                    #expect(!opening.isConfirmed && opening.file(generation: token) == nil)
                    let confirmed = opening.confirm(generation: token)
                    try #require(confirmed)
                    let file = try #require(opening.file(generation: token))
                    #expect(file.byteCount == preview.byteCount && file.byteCount > 0)
                    #expect(file.format == format.fileFormat && file.separator == format.separator)
                    if let reference {
                        let identical = file.data == reference
                        #expect(identical)
                    } else {
                        reference = file.data
                    }
                    #expect(!opening.share.busy && opening.share.outcome == nil)
                    opening.discard(generation: token)
                    #expect(opening.preview == nil && opening.file(generation: token) == nil)
                }
            }
        }
    }

    @Test func pendingPreparationKeepsItsCancellationAndNeverRetriesOnItsOwn() async throws {
        let fixture = try await CollectionExportRaceSetup()
        defer { try? fixture.stores.resources.dispose() }
        let opening = fixture.open()
        defer { opening.close() }
        try await onPage(opening, size: .large) { host in
            try await host.change(to: .redCarpet)
            let task = try await fixture.startAndHold(opening)
            let token = opening.generation
            do {
                try await host.change(to: .driveIn)
                try await host.checkActions(["export.cancel"])
                #expect(opening.state == .working && opening.generation == token)
            } catch {
                opening.cancel(generation: opening.generation)
                await fixture.gate.release()
                await task.value
                throw error
            }
            opening.cancel(generation: token)
            await fixture.gate.release()
            await task.value
            try await host.change(to: .redCarpet)
            try await host.checkActions(["export.retry", "export.prepare"])
            #expect(opening.state == .cancelled && opening.preview == nil && !opening.isConfirmed)
            await fixture.expectCalls([.json], peak: 1, cancelledFirst: true)
        }
    }

    private func onPage(_ opening: CollectionExportOpening, size: DynamicTypeSize,
                        run: @MainActor (ExportThemeHost) async throws -> Void) async throws {
        let host = ExportThemeHost()
        host.display.applyPreset(.filmNoir)
        let page = CollectionExportView(opening: opening)
            .frame(width: 280, height: 760, alignment: .topLeading)
            .environment(\.collectionExportGeometry, { key, frame in host.frames.latest[key] = frame })
            .environment(\.dynamicTypeSize, size)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: true, reduceTransparency: true, increasedContrast: true))
            .background { AppearanceHostedPage(sink: host.probe).hidden() }
            .movieClubAppearance(host.display)
        let window = try SettledHostingWindow(rootView: page, viewport: CGSize(width: 280, height: 760))
        defer { window.close() }
        try await window.show()
        try await dataSafetyEventually("Die Exportauswahl ist bereit.") { host.probe.sample != nil }
        try await run(host)
        #expect(window.appearances == 1 && window.departures == 0)
    }
}

@MainActor
private final class ExportThemeHost {
    let display = DisplaySettings.transient()
    let frames = CollectionExportHostingFrames()
    let probe = AppearanceHostProbe()

    func change(to preset: DisplaySettings.AppearancePreset) async throws {
        let before = try #require(probe.sample)
        display.applyPreset(preset)
        try await dataSafetyEventually("Das Exportfenster übernimmt die neue Palette.") {
            self.probe.sample?.canvas != before.canvas
        }
        #expect(probe.sample?.identity == before.identity)
    }

    func checkActions(_ names: [String]) async throws {
        try await dataSafetyEventually("Exportaktionen erscheinen in der Lesespalte.") {
            names.allSatisfy { self.frames.latest[$0]?.isEmpty == false }
        }
        let page = try #require(frames.latest["page"])
        #expect(page.width <= 281)
        for name in names {
            let rect = try #require(frames.latest[name])
            #expect(rect.height >= 48 && rect.width >= 44)
            #expect(rect.minX >= page.minX - 1 && rect.maxX <= page.maxX + 1)
        }
    }
}
#endif
