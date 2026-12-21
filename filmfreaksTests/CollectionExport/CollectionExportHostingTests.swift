#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct CollectionExportHostingTests {
    private let choices = [
        "export.movies.both", "export.movies.watched", "export.movies.backlog",
        "export.ratings.none", "export.ratings.mine", "export.ratings.all", "export.full"
    ]
    private let consent = ["export.backlog.include", "export.backlog.exclude"]
    private let fieldsAndPreparation = [
        "export.names", "export.comments", "export.locations",
        "export.format.json", "export.format.semicolon", "export.format.comma", "export.prepare"
    ]
    private let review = [
        "export.group", "export.preview.filename", "export.preview.format", "export.preview.bytes",
        "export.preview.version", "export.preview.time", "export.preview.zone", "export.preview.movies",
        "export.preview.scope", "export.preview.fields", "export.preview.films", "export.preview.watched",
        "export.preview.backlog", "export.preview.rated", "export.preview.unrated", "export.preview.ratings"
    ]

    @Test(arguments: [280, 320, 540, 768, 1024])
    func choicesStatusAndPreparedFilesRemainReachable(width: Int) async throws {
        let fixture = try await CollectionExportRaceSetup()
        defer { try? fixture.stores.resources.dispose() }
        fixture.stores.movies.currentGroupName = "Die lange Filmnacht der Freundinnen und Freunde des Kinos"
        fixture.stores.users.selectedUser = YearInReviewHistory.a
        let window = try CollectionExportHostingWindow(width: width)
        defer { window.close() }
        try await checkSelectionAndReview(window, fixture: fixture)
        try await checkProblems(window, stores: fixture.stores)
        #expect(window.verifiedLayoutCount == 160)
    }

    private func checkSelectionAndReview(
        _ window: CollectionExportHostingWindow, fixture: CollectionExportRaceSetup
    ) async throws {
        let opening = fixture.open()
        defer { opening.close() }
        let controls = choices + consent + fieldsAndPreparation
        try await window.check("Nur Filme", opening: opening, actions: choices + fieldsAndPreparation,
                               texts: ["export.group"])
        opening.choose(.full, generation: opening.generation)
        opening.choose(.locations, generation: opening.generation)
        opening.choose(.format(.csv(.semicolon)), generation: opening.generation)
        try #require(opening.form?.canPrepare == false)
        try await window.check("Backlog offen", opening: opening, actions: controls, texts: ["export.group"])
        #expect(opening.task == nil && opening.preview == nil)
        opening.choose(.backlog(.include), generation: opening.generation)
        try #require(opening.form?.canPrepare == true)
        let task = try await fixture.startAndHold(opening)
        do {
            try await window.check("Vorbereitung", opening: opening, actions: ["export.cancel"],
                                   texts: ["export.group", "export.status"])
        } catch {
            opening.cancel(generation: opening.generation)
            await fixture.gate.release()
            await task.value
            throw error
        }
        opening.cancel(generation: opening.generation)
        await fixture.gate.release()
        await task.value
        try #require(opening.state == .cancelled)
        try await window.check("Abbruch", opening: opening, actions: ["export.retry"] + controls,
                               texts: ["export.group", "export.status"])
        for format in [CollectionExportFormat.csv(.semicolon), .csv(.comma), .json] {
            opening.choose(.format(format), generation: opening.generation)
            opening.prepare(generation: opening.generation)
            await opening.task?.value
            let preview = try #require(opening.preview)
            #expect(preview.format == format && preview.byteCount > 0)
            #expect(preview.filmCount == 12 && preview.ratingCount == 20)
            #expect(preview.csvDataRows == (format == .json ? nil : 22))
            let csv = ["export.preview.rows", "export.preview.markers"]
            let values = review + (format == .json ? [] : csv) + ["export.preview.local"]
            try await window.check("Kontrolle \(format)", opening: opening, actions: ["export.edit"],
                                   texts: values)
            #expect(!opening.isConfirmed)
            opening.discard(generation: opening.generation)
            #expect(opening.preview == nil)
        }
    }

    private func checkProblems(
        _ window: CollectionExportHostingWindow, stores: CollectionExportTestStores
    ) async throws {
        stores.publish(watched: CollectionExportHistory.watched)
        let opening = stores.openExport(byteLimit: 1)
        defer { opening.close() }
        opening.choose(.movies(.backlog), generation: opening.generation)
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        try #require(opening.state == .empty)
        let controls = choices + fieldsAndPreparation
        try await window.check("Leere Liste", opening: opening, actions: controls,
                               texts: ["export.group", "export.status"])
        opening.choose(.movies(.both), generation: opening.generation)
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        try #require(opening.state == .failed(.byteLimitExceeded))
        try await window.check("Größenlimit", opening: opening, actions: ["export.retry"] + controls,
                               texts: ["export.group", "export.status"])
        stores.groups.discovery.account = .noAccount
        try #require(opening.state == .unavailable)
        try await window.check("Zugriff entzogen", opening: opening, actions: ["export.reset"],
                               texts: ["export.status"])
    }
}
#endif
