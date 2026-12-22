#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieSearchThemeDiscoveryTests {
    @Test func bothPerspectivesKeepTheFreshReadAndAnchorsAcrossAppearanceWrites() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport, includePopular: true)
        defer { window.close() }
        MovieSearchPerspectiveExamples.prepare(window.movies, window.users)
        await window.load()
        let observation = MovieSearchFilterHost(window)
        let host = try observation.mount()
        defer { observation.close(host) }
        try await observation.waitUntilMounted()
        let model = window.model
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        let identity = try #require(observation.appearance.sample?.identity)
        for perspective in [MovieRecommendationPerspective.club, .personal] {
            if perspective == .personal {
                try await MovieSearchPerspectiveExamples.choose(.personal, in: window)
            }
            let key = try #require(model.discoveryRead?.key)
            try #require(key.perspective == perspective)
            let rows = model.discoveryRows
            let date = transport.clock.date
            try #require(rows.count == 2)
            for row in rows {
                let value = try #require(row.value)
                try #require(value.freshUntil > date)
            }
            let cards = try #require(model.clubCards)
            model.discoveryScrollPositionID = kind.rawValue
            model.updateShelfAnchor(202, for: kind, cards: cards, context: window.collection.actionContext)
            model.updateShelfAnchor(301, for: .popular, cards: cards, context: window.collection.actionContext)
            let anchors = model.shelfScrollPositionIDs
            try #require(anchors[kind.rawValue] == 202 && anchors["popular"] == 301)
            let waiters = model.discoveryWaiters
            let reads = transport.subscriptions
            let rankings = window.projections
            let calls = transport.calls
            try #require(!waiters.isEmpty && !calls.isEmpty && rankings > 0)

            observation.display.applyPreset(perspective == .club ? .driveIn : .redCarpet)
            let stored = window.store.defaults.string(forKey: DisplaySettings.Keys.surfaceStyle)
            #expect(stored == observation.display.surfaceStyle.rawValue)
            await observation.signalDefaults()
            let expected = perspective == .club ? [9, 22, 50] : [27, 11, 20]
            try await dataSafetyEventually("Die geöffnete Ansicht muss das andere Design anzeigen.") {
                observation.appearance.sample?.canvas == expected
            }
            #expect(observation.appearance.sample?.identity == identity)
            #expect(observation.requests == 0)
            #expect(model.discoveryWaiters == waiters)
            #expect(model.discoveryRead?.key == key)
            #expect(model.discoveryRows == rows)
            #expect(model.clubCards == cards)
            #expect(model.discoveryScrollPositionID == kind.rawValue)
            #expect(model.shelfScrollPositionIDs == anchors)
            #expect(window.projections == rankings)
            #expect(transport.subscriptions == reads)
            #expect(transport.calls == calls)
            #expect(transport.popularCalls == 1)
        }
    }

    @Test func providerRegionAndForceStillReachTheBoundLoaderOnceEach() async throws {
        let source = MovieDiscoveryProgressTestSource(kinds: [.preferredProviders])
        let window = try MovieSearchClubTestWindow(MovieSearchClubTestTransport(), client: source.client)
        defer { source.finishAll(); window.close() }
        let defaults = window.store.defaults
        let providers = WatchProviderPreferencesStore(defaults: defaults)
        let observation = MovieSearchFilterHost(window)
        let host = try observation.mount()
        defer { observation.close(host) }
        try await observation.waitUntilMounted()
        let initial = Task { await window.load() }
        try await finish(source, index: 0, region: "DE", providers: [])
        await initial.value
        let key = try #require(window.model.discoveryRead?.key)

        providers.setPreferredProviderIDs([17], regionCode: "AT")
        defaults.set(" de ", forKey: WatchProvidersRegionSettings.storageKey)
        await observation.signalDefaults()
        providers.setPreferredProviderIDs([8], regionCode: "DE")
        await observation.signalDefaults()
        try await finish(source, index: 1, region: "DE", providers: [8])
        try await observation.waitForLoads(1)
        #expect(observation.requests == 1)
        let updated = try #require(window.model.discoveryRead?.key)
        #expect(updated != key && updated.preferences.providers == [8])

        defaults.set("AT", forKey: WatchProvidersRegionSettings.storageKey)
        await observation.signalDefaults()
        try await finish(source, index: 2, region: "AT", providers: [17])
        try await observation.waitForLoads(2)
        #expect(observation.requests == 2)
        let regional = try #require(window.model.discoveryRead?.key)
        #expect(regional != updated && regional.preferences.region == "AT")

        // A direct defaults write does not post the provider-specific signal.
        defaults.set([18, 17, 18], forKey: WatchProviderPreferencesStore.storageKey(for: "AT"))
        await observation.signalDefaults()
        try await finish(source, index: 3, region: "AT", providers: [17, 18])
        try await observation.waitForLoads(3)
        let direct = try #require(window.model.discoveryRead?.key)
        #expect(direct != regional)

        providers.setPreferredProviderIDs([17, 18], regionCode: "AT")
        let refresh = Task { await window.load(force: true, kind: .preferredProviders) }
        try await finish(source, index: 4, region: "AT", providers: [17, 18], force: true)
        await refresh.value
        #expect(window.model.discoveryRead?.key == direct)
        #expect(source.calls.count == 5 && observation.requests == 3)
    }

    private func finish(_ source: MovieDiscoveryProgressTestSource, index: Int, region: String,
                        providers: Set<Int>, force: Bool = false) async throws {
        try await dataSafetyEventually("Der isolierte Anbieterabruf muss gestartet sein.") {
            source.calls.count > index
        }
        let call = source.calls[index]
        #expect(call.kind == .preferredProviders && call.force == force)
        #expect(call.request.regionCode == region)
        #expect(call.request.preferredProviderIDs == providers)
        let value = MovieDiscoveryProgressTestSupport.value(.preferredProviders, id: 501 + index)
        source.send(.loaded(value), call: index, finish: true)
    }
}
#endif
