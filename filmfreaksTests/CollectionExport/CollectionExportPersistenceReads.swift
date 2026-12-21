#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension CollectionExportPersistenceFixture {
    func read(
        _ expected: Rating?, format: CollectionExportFormat, outcome: CollectionExportShareOutcome = .finished
    ) async throws {
        let before = try CollectionExportPersistenceState(self)
        let captured = try CollectionExportSource.capture(
            movies: f.movies, users: f.users, groups: groups, expected: f.movies.ratingWriteContext,
            memberActivationID: f.users.groupActivationID
        ).get()
        before.verify("Quelle erfasst")
        let inventory = try await captured.validated()
        let rows: [Rating] = expected.map { [$0] } ?? []
        let matched = inventory.watched.first { $0.id == key.movieId }?.ratings == rows
        try #require(matched, "Bewertungsstand der Quelle")
        before.verify("Quelle geprüft")
        let shell = AppShellState()
        let opening = try begin(in: shell, format: format)
        defer {
            shell.collectionExport.end(id: opening.id)
            before.verify("Ziel verlassen")
        }
        before.verify("Auswahl")
        opening.prepare(generation: opening.generation)
        before.verify("Vorbereitung")
        await opening.task?.value
        let count = expected == nil ? 2 : 3
        let ready = opening.preview?.ratingCount == count && opening.preview?.filmCount == 4
            && opening.preview?.format == format && !opening.isConfirmed
        try #require(ready, "Vorschau")
        before.verify("Vorschau")
        let receiver = CollectionExportPersistenceReceiver()
        let data = try await receiver.read(opening: opening, navigation: shell, before: before, outcome: outcome)
        let consumed = outcome == .finished
        let disposition = consumed
            ? opening.preview == nil && opening.options == CollectionExportOptions()
            : opening.preview?.byteCount == data.count
        try #require(disposition, "Status nach Übergabe")
        try validate(data, format: format, expected: expected)
        before.verify("Datei geprüft")
    }

    func interruptPreparation(cancel: Bool) async throws {
        let before = try CollectionExportPersistenceState(self)
        let shell = AppShellState()
        let gate = CollectionExportPausedWriter()
        let opening = try begin(in: shell, format: .csv(.comma), writer: gate.writer)
        defer {
            shell.collectionExport.end(id: opening.id)
            before.verify("Ziel verlassen")
        }
        opening.prepare(generation: opening.generation)
        let task = try #require(opening.task)
        let held = await gate.waitUntilHeld(or: task)
        try #require(held, "Schreiber erreicht")
        before.verify("Schreiber angehalten")
        if cancel { opening.cancel(generation: opening.generation) }
        before.verify("Vor Freigabe des Schreibers")
        await gate.release(failure: cancel ? nil : .encodingFailed)
        await task.value
        let state: CollectionExportState = cancel ? .cancelled : .failed(.encodingFailed)
        let blocked = opening.state == state && opening.preview == nil && !opening.isConfirmed
        try #require(blocked, "Abbruch oder Schreibfehler")
        before.verify("Auftrag beendet")
    }

    private func begin(
        in shell: AppShellState, format: CollectionExportFormat, writer: CollectionExportWriter = .standard
    ) throws -> CollectionExportOpening {
        let context = f.movies.ratingWriteContext
        shell.activate(context: context)
        shell.selectedTab = .settings
        shell.settingsPath = [.collectionExport]
        let time = CollectionExportTime(exportedAt: f.now, calendar: Calendar(identifier: .gregorian),
                                        timeZone: .gmt, locale: Locale(identifier: "de_DE"))
        let started = shell.collectionExport.begin(movies: f.movies, users: f.users, groups: groups,
                                                    expected: context, time: { time }, writer: writer)
        let opening = try #require(started)
        opening.configure(options: CollectionExportRevocation.sensitive, format: format, generation: opening.generation)
        return opening
    }

    private func validate(_ data: Data, format: CollectionExportFormat, expected: Rating?) throws {
        let document: CollectionExportDocument
        switch format {
        case .json: document = try CollectionExportJSONReader.read(data)
        case .csv(.comma): document = try CollectionExportCSVReader.document(data, delimiter: 44)
        case .csv(.semicolon): document = try CollectionExportCSVReader.document(data, delimiter: 59)
        }
        let target = document.films.filter { $0.title == f.watched.title }
        let controls = document.films.filter { $0.title != f.watched.title }
        let controlValues = controls.flatMap(\.ratings)
        let intact = controls.count == 3 && controlValues.count == 2
            && controlValues.compactMap(\.fazitScore).sorted() == [3, 9] && target.count == 1
        try #require(intact, "Kontrollfilme")
        let rows = target.flatMap(\.ratings)
        let published: [Rating] = expected.map { [$0] } ?? []
        let actual = f.movies.movies.first { $0.id == key.movieId }?.ratings
        let matching = published == actual && rows.count == published.count
            && rows.first?.comment == expected?.comment && rows.first?.fazitScore == expected?.fazitScore
            && rows.first?.reviewerName == expected?.reviewerName
        try #require(matching, "Veröffentlichter Beitrag")
    }
}
#endif
