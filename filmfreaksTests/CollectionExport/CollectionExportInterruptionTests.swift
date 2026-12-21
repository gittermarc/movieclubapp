#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct CollectionExportInterruptionTests {
    enum Change: Sendable { case cache, journal, activation, account, ticket, readAccess, correction }

    /// One publication reaches the form, a suspended writer, an unconfirmed
    /// preview and an outstanding provider load on exactly the same stores.
    @Test(arguments: [Change.cache, .journal, .activation, .account, .ticket, .readAccess, .correction])
    func onePublicationRevokesEveryPhase(change: Change) async throws {
        try await CollectionExportShareRig.check(format: .csv(.comma)) { rig in
            let stores = rig.stores
            stores.movies.currentGroupName = "Filmclub"
            let source = try stores.capture().get()
            let gate = CollectionExportPausedWriter()
            let form = stores.openExport()
            let worker = stores.openExport(writer: gate.writer)
            let preview = stores.openExport()
            defer {
                form.close()
                worker.close()
                preview.close()
            }
            for opening in [form, worker, preview] {
                opening.configure(options: CollectionExportRevocation.sensitive,
                                  format: .csv(.semicolon), generation: opening.generation)
            }
            preview.prepare(generation: preview.generation)
            await preview.task?.value
            try #require(preview.preview?.ratingCount == 20 && !preview.isConfirmed)
            try #require(form.form != nil && form.options == CollectionExportRevocation.sensitive)
            try #require(stores.movies.movies.first?.ratings.count == 3)
            rig.tap()
            let sheet = try await rig.mounted()
            let provider = try sheet.provider()
            let type = sheet.item.typeIdentifier
            let approved = try #require(rig.opening.file(generation: rig.opening.generation))
            try await CollectionExportShareRead(provider, type: type).expect(approved.data)

            worker.prepare(generation: worker.generation)
            let task = try #require(worker.task)
            let held = await gate.waitUntilHeld(or: task)
            try #require(held)
            let originals = [form, worker, preview, rig.opening].map { ($0, $0.generation) }
            #expect(worker.state == .working && stores.current(source))
            let queued = CollectionExportShareRead(provider, type: type)
            // No suspension until every original generation has been withdrawn.
            stores.interruptExport(change, source: source)
            for (opening, token) in originals {
                #expect(opening.generation != token)
                #expect(opening.state == .unavailable && opening.preview == nil)
                #expect(opening.options == CollectionExportOptions() && opening.format == .json)
                opening.prepare(generation: token)
                #expect(!opening.confirm(generation: token))
                #expect(opening.file(generation: token) == nil)
            }
            await gate.release()
            await task.value
            let cancelled = await gate.cancelledFirst
            #expect(cancelled && worker.preview == nil && worker.state == .unavailable)
            try await queued.expect(nil)
            try await dataSafetyEventually("Der widerrufene Dialog muss genau einmal schließen.") {
                sheet.dismissals == 1
            }
            sheet.remove()
            sheet.events.complete(.finished)
            try await CollectionExportShareRead(provider, type: type).expect(nil)
            #expect(rig.handoff.activeSessionID == nil && rig.opening.share.outcome == nil)
            #expect(rig.factories == 1 && rig.writes.value == 1)
            let fresh = stores.openExport()
            defer { fresh.close() }
            #expect(fresh.state == .initial && fresh.options == CollectionExportOptions())
            #expect(fresh.task == nil && !fresh.isConfirmed)
            if case .correction = change {
                let updated = try await fresh.checkedExport(options: CollectionExportRevocation.sensitive, format: .json)
                let document = try CollectionExportJSONReader.read(updated.file.data)
                let corrected = document.films.first?.ratings.last?.comment == "Korrigierter Text"
                #expect(corrected && updated.preview.ratingCount == 20)
                #expect(sheet.item.read() == nil)
            }
        }
    }

    @Test func aWriteFailureAloneKeepsTheReadLease() async throws {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        let target = GroupDiscoveryTestFixtures.context(scope: .shared)
        let fixture = try MovieRatingIntegrationFixture(groupId: target.id)
        defer { fixture.cleanup() }
        let rig = try CollectionExportDurabilitySetup(pendingSync: true, reusing: fixture)
        let reader = GroupDiscoveryTestReader()
        reader.add(target)
        let groups = CloudKitGroupStore(reader: reader, defaults: fixture.defaults, notificationCenter: NotificationCenter())
        let discovery = await groups.refresh()
        try #require(discovery.availability(for: target.id) == .verified)
        let movies = rig.movies
        let row = fixture.rating("Lokale Bewertung")
        let saved = await movies.upsertRating(for: fixture.movie.id, rating: row, context: movies.ratingWriteContext)
        try #require(saved == .savedPendingSync)
        let time = try CollectionExportProjectionFixture.time()
        let opening = CollectionExportOpening(
            movies: movies, users: rig.users, groups: groups, expected: movies.ratingWriteContext,
            time: { time }, ownsTarget: { _ in true }
        )
        defer { opening.close() }
        let options = CollectionExportOptions(movies: .watched, ratings: .all, comments: true)
        let approved = try await opening.checkedExport(options: options, format: .json)
        let token = opening.generation
        let revision = movies.libraryRevision
        try #require(fixture.cloud.sent.isEmpty && approved.preview.ratingCount == 1)

        // Only this explicit flush enables the in-memory transport. Discovery
        // still attests to the same readable root, with the original ticket.
        fixture.cloud.handler = { _ in throw GroupDiscoveryTestFixtures.denied }
        fixture.network.online = true
        try await fixture.flush(movies)
        fixture.network.online = false
        let pending = try fixture.pending(movies, groupId: target.id)
        try #require(pending.count == 1 && pending.first?.block == .permanentFailure)
        #expect(movies.libraryRevision == revision && groups.discovery == discovery)
        let retained = try #require(opening.file(generation: token))
        let identical = retained.data == approved.file.data
        #expect(identical && opening.isConfirmed && opening.generation == token)
        let document = try CollectionExportJSONReader.read(retained.data)
        let preserved = document.films.first?.ratings.first?.comment == row.comment
        #expect(preserved)
        #expect(reader.requestedRoots.count == 1 && fixture.cloud.sent.count == 1)
        #expect(fixture.loader.requestedGroups.isEmpty)
    }
}
#endif
