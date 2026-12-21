#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
import UniformTypeIdentifiers
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct CollectionExportReceiverTests {
    @Test(arguments: [CollectionExportFormat.json, .csv(.semicolon), .csv(.comma)])
    func independentWindowsDeliverOnlyTheirChosenRepresentation(format: CollectionExportFormat) async throws {
        try await CollectionExportShareRig.check(format: format) { export in
            let stores = export.stores
            let clock = YearInReviewClock {
                YearInReviewMoment(now: YearInReviewHistory.now, timeZone: .gmt, locale: Locale(identifier: "de_DE"))
            }
            let model = YearInReviewModel(
                movies: stores.movies, users: stores.users, expected: stores.movies.ratingWriteContext, clock: clock
            )
            defer { model.close() }
            model.start()
            _ = try await model.finishedSnapshot()
            let card = try model.chooseHistoryCardExtras(.club)
            let visible = try await model.generateTestPreview(cardID: card)
            let review = YearInReviewShareProbe()
            review.tap(model, cardID: card)
            export.tap()
            let image = try await review.mounted()
            defer {
                if image.isAttached {
                    image.isAttached = false
                    image.events.didDismiss()
                }
            }
            let document = try await export.mounted()
            let left = try #require(review.handoff.activeSessionID)
            let right = try #require(export.handoff.activeSessionID)
            #expect(left != right)
            let approved = try #require(export.opening.file(generation: export.opening.generation))
            let images = image.item.providers(requireLive: false)
            try #require(images.count == 1)
            let png = try #require(images.first)
            let file = try document.provider()
            let imageType = UTType.png.identifier
            let fileType = format == .json ? UTType.json.identifier : UTType.commaSeparatedText.identifier
            #expect(png.registeredTypeIdentifiers == [imageType])
            #expect(file.registeredTypeIdentifiers == [fileType])
            #expect(!png.hasItemConformingToTypeIdentifier(UTType.json.identifier))
            #expect(!png.hasItemConformingToTypeIdentifier(UTType.commaSeparatedText.identifier))
            #expect(!file.hasItemConformingToTypeIdentifier(UTType.image.identifier))
            let cardRead = CollectionExportShareRead(png, type: imageType)
            let exportRead = CollectionExportShareRead(file, type: fileType)
            try await cardRead.expect(visible.png)
            try await exportRead.expect(approved.data)
            _ = try YearInReviewPNGProbe.decode(visible.png)
            let decoded: CollectionExportDocument
            switch format {
            case .json:
                decoded = try CollectionExportJSONReader.read(approved.data)
            case .csv(let separator):
                decoded = try CollectionExportCSVReader.document(approved.data, delimiter: separator == .comma ? 44 : 59)
            }
            #expect(decoded.films.count == 12 && decoded.films.flatMap(\.ratings).count == 20)
            #expect(decoded.selection.backlogRatings && decoded.selection.ratings == .all)

            // Withdraw one window with both providers already waiting. Its
            // neighbour keeps its own handoff, visible version and exact bytes.
            let nextCardRead = CollectionExportShareRead(png, type: imageType)
            let nextExportRead = CollectionExportShareRead(file, type: fileType)
            if format == .json {
                export.shell.selectedTab = .movies
                export.shell.selectedTab = .settings
                try await nextExportRead.expect(nil)
                try await nextCardRead.expect(visible.png)
                #expect(export.shell.collectionExport.opening == nil)
                #expect(model.cardPreview.result === visible && review.handoff.activeSessionID == left)
                #expect(image.dismissCount == 0)
            } else {
                model.leaveCardTarget()
                try await nextCardRead.expect(nil)
                try await nextExportRead.expect(approved.data)
                #expect(model.cardPreview.result == nil && export.handoff.activeSessionID == right)
                #expect(document.dismissals == 0 && export.opening.isConfirmed)
            }
            #expect(review.factoryCount == 1 && export.factories == 1 && export.writes.value == 1)
            image.isAttached = false
            image.events.didDismiss()
            document.remove()
            #expect(export.handoff.activeSessionID == nil && review.handoff.activeSessionID == nil)
        }
    }
}
#endif
