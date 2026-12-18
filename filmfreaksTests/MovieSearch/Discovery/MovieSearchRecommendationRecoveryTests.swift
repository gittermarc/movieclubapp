import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchRecommendationRecoveryTests {
    private let kind = MovieDiscoveryShelfKind.personalizedRecommendations

    @Test func aDelayedUndoCannotReplaceTheSecondWindowsNewDecision() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        rig.movies.movies = MovieSearchPerspectiveExamples.sharedPlan
        let owner = rig.makeStore()
        let context = try await rig.loadedContext(owner)
        let first = MovieSearchFeedbackWindow(rig, owner)
        let second = MovieSearchFeedbackWindow(rig, owner)
        defer { first.close(); second.close() }
        try await first.present()
        try await second.present()
        let original = Array(201..<213)
        let promoted = Array(202..<214)

        @MainActor
        func hide(in window: MovieSearchFeedbackWindow, actions: MovieFeedbackActions) async throws
            -> MovieFeedbackActions.Receipt {
            let card = try MovieSearchPerspectiveExamples.item(window.model, id: 201)
            let key = window.collection.actionContext
            let generation = try #require(card.club?.generation)
            actions.hide(card.result, in: owner, visibility: owner.visibility(for: context.writeContext),
                         origin: .discovery(key, generation: generation)) {
                window.model.acceptsCard(card, action: .hide, context: key)
            }
            try await dataSafetyEventually("Both windows must show the confirmed replacement.") {
                !actions.busy && first.cards == promoted && second.cards == promoted
            }
            return try #require(actions.receipt)
        }

        let local = MovieFeedbackActions()
        let other = MovieFeedbackActions()
        let old = try await hide(in: first, actions: local)
        let settings = try #require(SettingsHiddenRecommendations(owner))
        let retry = await settings.restore(old.entry, in: owner)
        #expect(retry == nil)
        try await dataSafetyEventually("Settings must restore the movie in both active windows.") {
            first.cards == original && second.cards == original
        }
        let replacement = try await hide(in: second, actions: other)
        #expect(replacement.entry.changeID != old.entry.changeID)
        let writes = rig.files.writes.value
        local.undo(old, in: owner) { true }
        #expect(!local.busy)
        await owner.load(context: context)
        #expect(owner.entries == [replacement.entry])
        #expect(rig.files.writes.value == writes)
        #expect(first.cards == promoted && second.cards == promoted)
        #expect(first.source.calls.count == 1 && second.source.calls.count == 1)
    }

    @Test func legacyHitRemainsGenericThroughTheRealCardProjection() async throws {
        let disk = try DiscoveryOriginDiskFixture()
        defer { disk.remove() }
        let bytes = try disk.writeLegacy(negative: false)
        let request = disk.request(title: "Unser lokaler Titel")
        let transport = MovieSearchClubTestTransport()
        transport.clock.date = disk.now
        let reader = disk.service { _, _ in
            Issue.record("Unexpected request despite a fresh legacy response")
            throw TMDbError.requestFailed
        }
        let window = try MovieSearchClubTestWindow(transport, client: transport.client(service: reader))
        defer { window.close() }
        window.movies.movies = request.existingWatched
        await window.load()
        #expect(transport.plans == [[42]])
        #expect(window.row?.shelf.seedTitle == nil)
        let item = try MovieSearchPerspectiveExamples.item(window.model, id: 70)
        #expect(item.explanation?.summary == "Ein Vorschlag von TMDb")
        #expect(item.explanation?.details.isEmpty == true)
        let result = try #require(window.ranked.first)
        #expect(result.score == nil && result.reasons == [.general])
        let retained = try Data(contentsOf: disk.file(for: request))
        #expect(retained == bytes)
    }

    @Test func onlySuccessfulRetrySurvivesASecondReaderAndExpiredActionsStayDead() async throws {
        let transport = MovieSearchClubTestTransport()
        transport.failingSeeds = [13]
        let window = try MovieSearchClubTestWindow(transport)
        defer { window.close() }
        let plan = MovieDiscoveryOriginFixture.request().transport(for: kind)
        await window.load()
        #expect(window.row?.phase == .partial && window.row?.canRetry == true)
        let first = transport.service(directory: window.store.rootURL)
        let partial = await first.readCachedResponse(kind: kind, transport: plan)
        #expect(partial == nil)
        await window.load()
        #expect(transport.calls == [11, 12, 13])

        transport.failingSeeds = []
        await window.load(force: true, kind: kind)
        let reader = transport.service(directory: window.store.rootURL)
        let cached = await reader.readCachedResponse(kind: kind, transport: plan)
        let full = try #require(cached)
        #expect(window.row?.phase == .ready)
        #expect(full.response == window.row?.value?.unfilteredResponse)
        let item = try MovieSearchPerspectiveExamples.item(window.model, id: 201)
        let context = window.collection.actionContext
        #expect(window.model.acceptsCard(item, action: .detail, context: context))
        transport.clock.date = full.usableUntil.addingTimeInterval(1)
        #expect(window.row?.value == nil)
        #expect(!window.model.acceptsCard(item, action: .detail, context: context))
        let expired = await reader.readCachedResponse(kind: kind, transport: plan)
        #expect(expired == nil)
        #expect(transport.calls == [11, 12, 13, 11, 12, 13])
    }
}
