#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportOpeningLifetimeTests {
    @Test func leavingTheTargetRetiresConsentAndOnlyAFreshOpeningCanPrepare() async throws {
        try await CollectionExportRevocation.check { test in
            let old = test.opening
            old.leaveTarget()
            let next = test.stores.openExport()
            defer { next.close() }
            #expect(next.state == .initial)
            #expect(next.options == CollectionExportOptions())
            #expect(next.format == .json)
            #expect(next.generation != test.token)
            #expect(next.file(generation: test.token) == nil)
            next.prepare(generation: next.generation)
            await next.task?.value
            let generation = next.generation
            let preview = try #require(next.preview)
            #expect(preview.ratingCount == 0)
            let accepted = next.confirm(generation: test.token)
            #expect(!accepted)
            #expect(next.file(generation: generation) == nil)
            old.reset(generation: old.generation)
            old.prepare(generation: old.generation)
            #expect(old.state == .unavailable)
            #expect(old.task == nil)
            #expect(next.preview == preview)
            #expect(next.generation == generation)
        }
    }

    @Test func sessionLossBeforeTheFirstTapDropsSensitiveChoices() async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: YearInReviewHistory.watched)
        let opening = stores.openExport()
        defer { opening.close() }
        opening.configure(options: CollectionExportRevocation.sensitive, format: .csv(.comma),
                          generation: opening.generation)
        let token = opening.generation
        stores.users.invalidateRefreshSession()
        #expect(opening.options == CollectionExportOptions())
        #expect(opening.format == .json)
        opening.prepare(generation: token)
        #expect(opening.state == .unavailable)
        #expect(opening.task == nil)
    }

    @Test(arguments: [false, true])
    func aSessionChangeDuringWritingDiscardsBothLateSuccessAndError(fail: Bool) async throws {
        let rig = try await CollectionExportRaceSetup()
        defer { try? rig.stores.resources.dispose() }
        let opening = rig.open()
        defer { opening.close() }
        opening.configure(options: rig.sensitive, format: .json, generation: opening.generation)
        let running = try await rig.startAndHold(opening)
        let token = opening.generation
        rig.stores.users.invalidateRefreshSession()
        // No callback, observable notification or state read between loss and completion.
        await rig.gate.release(failure: fail ? .encodingFailed : nil)
        await running.value
        #expect(opening.state == .unavailable)
        #expect(opening.options == CollectionExportOptions())
        #expect(opening.preview == nil)
        #expect(opening.generation != token)
        #expect(opening.file(generation: token) == nil)
    }

    @Test func evenARecoveredReadInterruptionCancelsTheSuspendedWriter() async throws {
        let rig = try await CollectionExportRaceSetup()
        defer { try? rig.stores.resources.dispose() }
        let opening = rig.open()
        defer { opening.close() }
        opening.configure(options: rig.sensitive, format: .csv(.comma), generation: opening.generation)
        let running = try await rig.startAndHold(opening)
        let movies = rig.stores.movies
        let key = movies.groupKey(movies.currentGroupId)
        movies.cacheLoadErrors[key] = "Unlesbar"
        movies.cacheLoadErrors.removeValue(forKey: key)
        #expect(opening.state == .unavailable)
        #expect(opening.options == CollectionExportOptions())
        await rig.gate.release()
        await running.value
        await rig.expectCalls([.csv(.comma)], peak: 1, cancelledFirst: true)
        #expect(opening.preview == nil)
        #expect(opening.state == .unavailable)
    }
}
#endif
