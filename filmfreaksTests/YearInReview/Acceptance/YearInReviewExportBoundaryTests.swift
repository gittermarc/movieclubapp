#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
import UniformTypeIdentifiers
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewExportBoundaryTests {
    /// The two presentations operate on the very same stores. The export
    /// already has a preview while the personal story is being played.
    @Test(arguments: [CollectionExportFormat.json, .csv(.semicolon), .csv(.comma)])
    func revokingThePersonalCoverOnlyStopsThePNGProvider(format: CollectionExportFormat) async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        let films = YearInReviewCreditFixture.movies.map { film in
            var item = film
            item.posterPath = ShellYearPoster(rawValue: film.id.uuid.15)?.path
            return item
        }
        stores.publish(watched: films, backlog: CollectionExportHistory.backlog)
        stores.users.selectedUser = YearInReviewHistory.a
        let export = try CollectionExportShareRig(stores)
        defer { export.close() }
        try await export.prepare(format)
        let generation = export.opening.generation
        let version = try #require(export.opening.shareVersion(generation: generation))
        #expect(export.opening.file(generation: generation) == nil)
        let cover = YearInReviewCoverProbe()
        let clock = YearInReviewClock {
            YearInReviewMoment(now: YearInReviewHistory.now, timeZone: .gmt, locale: Locale(identifier: "de_DE"))
        }
        let model = YearInReviewModel(movies: stores.movies, users: stores.users,
            expected: stores.movies.ratingWriteContext, clock: clock, imageClient: cover.client, coverPolicy: cover.policy)
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let credits = try await model.beginCredits()
        try #require(credits.reel.credits?.person.name == "Liv Berg")
        model.sendStory(.jump(.finale), token: credits.token)
        let finale = try #require(model.storyPage)
        model.sendStory(.openCard, token: finale.token)
        let id = try #require(model.cardID)
        model.setCardGeometry(.story, cardID: id)
        model.setCardOption(.title, enabled: true, cardID: id)
        let offer = try #require(model.coverControl(cardID: id))
        offer.set(true)
        let visible = try await model.generateTestPreview(cardID: id)
        try #require(visible.hasCover && visible.geometry == .story)
        #expect(export.opening.generation == generation && !export.opening.isConfirmed)
        let review = YearInReviewShareProbe()
        review.tap(model, cardID: id)
        export.tap()
        let image = try await review.mounted()
        defer { image.events.didDismiss() }
        let sheet = try await export.mounted()
        let file = try #require(export.opening.file(generation: generation))
        let document = try sheet.provider()
        let png = try image.pngProvider()
        let type = format == .json ? UTType.json.identifier : UTType.commaSeparatedText.identifier
        #expect(document.registeredTypeIdentifiers == [type])
        #expect(!document.hasItemConformingToTypeIdentifier(UTType.image.identifier))
        try checkContents(card: visible.text, data: file.data, format: format,
                          source: films + CollectionExportHistory.backlog)
        let first = CollectionExportShareRead(png, type: UTType.png.identifier)
        try await first.expect(visible.png)
        let stale = CollectionExportShareRead(png, type: UTType.png.identifier)
        let current = CollectionExportShareRead(document, type: type)
        let grant = try #require(cover.permission)
        grant.revoke()
        try await stale.expect(nil)
        try await current.expect(file.data)
        #expect(model.cardPreview.result == nil && export.opening.isConfirmed)
        #expect(export.opening.generation == generation && export.writes.value == 1)
        #expect(export.opening.shareVersion(generation: generation) == version)
        #expect(sheet.dismissals == 0 && cover.remote == 0)
    }

    /// Only the collection contains local film credits. Its v1 readers reject
    /// unexpected keys or columns and reconstruct repeated CSV film records.
    private func checkContents(card: String, data: Data, format: CollectionExportFormat,
                               source: [Movie]) throws {
        let expected = [
            "The Movie Club", "Mein Jahr 2026", "Stand 30. September 2026",
            "Filme mit meinem Beitrag · 4", "Stärkster Monat · März mit 3 Filmen",
            "Häufigstes Genre · Thriller bei 3 Filmen", "Spitzenfilm · Flut"
        ].joined(separator: "\n")
        #expect(card == expected)

        let export: CollectionExportDocument
        switch format {
        case .json:
            export = try CollectionExportJSONReader.read(data)
        case .csv(let separator):
            let delimiter: UInt8 = separator == .comma ? 44 : 59
            export = try CollectionExportCSVReader.document(data, delimiter: delimiter)
        }
        try #require(export.films.count == source.count)
        for (row, film) in zip(export.films, source) {
            let cast = film.cast?.map(\.name)
            let directors = film.directors?.map(\.name)
            #expect(row.title == film.title && row.year == film.year)
            #expect(row.cast == cast)
            #expect(row.directors == directors)
            #expect(row.genres == film.genres && row.watchedLocation == nil)
            try #require(row.ratings.count == film.ratings.count)
            for (record, rating) in zip(row.ratings, film.ratings) {
                #expect(record.reviewerName == rating.reviewerName)
                #expect(record.comment == rating.comment)
            }
        }
        let text = String(decoding: data, as: UTF8.self)
        let excluded = ["Filmzwilling", "Schon wieder du!", "Ø aus 2 anderen Bewertungen",
                        "Durchschnitt der anderen", "tmc-year-", "profile_path", "posterPath"]
        for marker in excluded {
            let absent = !text.contains(marker) && !card.contains(marker)
            #expect(absent, "Unerlaubter Rückblickinhalt · \(marker)")
        }
    }
}
#endif
