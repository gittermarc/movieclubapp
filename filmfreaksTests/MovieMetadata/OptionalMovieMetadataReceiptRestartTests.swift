import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct OptionalMovieMetadataReceiptRestartTests {
    private typealias Service = OptionalMovieMetadataService

    @Test(arguments: [false, true])
    func failureReceiptSurvivesRestartUntilFifteenMinuteBoundary(details: Bool) async throws {
        let resources = DataSafetyResources(component: "optional-metadata-failure-restart")
        defer { try? resources.dispose() }
        var now = Date(timeIntervalSince1970: 2_000_000_000)
        let observedAt = now
        var calls = 0
        let transport = Service.Transport(credits: { _ in
            calls += 1
            throw URLError(.notConnectedToInternet)
        }, details: { _ in
            calls += 1
            throw URLError(.notConnectedToInternet)
        })
        let request = Service.Request(key: details ? .details(42) : .credits(42), sourceID: UUID())
        let first = Service(transport: transport, now: { now },
                            receiptStorage: .init(defaults: resources.defaults))
        let original = await first.results(for: [request])
        #expect(original[request]?.payload == nil)
        #expect(calls == 1)

        now = observedAt.addingTimeInterval(899)
        let restarted = Service(transport: transport, now: { now },
                                receiptStorage: .init(defaults: resources.defaults))
        let held = await restarted.results(for: [request])
        #expect(calls == 1)
        #expect(held[request]?.observedAt == observedAt)
        #expect(held[request]?.retryAfter == observedAt.addingTimeInterval(900))

        now = observedAt.addingTimeInterval(900)
        _ = await restarted.results(for: [request])
        #expect(calls == 2)
        // A surviving old receipt does not apply to a genuinely new source.
        let newerSource = Service.Request(key: request.key, sourceID: UUID())
        _ = await restarted.results(for: [newerSource])
        #expect(calls == 3)
    }

    @Test func emptyCastReceiptSurvivesRestartUntilTwentyFourHoursWithoutPersonPayloads() async throws {
        let resources = DataSafetyResources(component: "optional-metadata-empty-restart")
        defer { try? resources.dispose() }
        var now = Date(timeIntervalSince1970: 2_000_000_000)
        let observedAt = now
        var calls = 0
        let transport = Service.Transport(credits: { _ in
            calls += 1
            return .init(cast: [], crew: [.init(id: 200, name: "Local crew", popularity: 9, job: "Director")])
        }, details: { _ in
            Issue.record("The empty-credits restart must not request details")
            throw URLError(.badServerResponse)
        })
        let request = Service.Request(key: .credits(42), sourceID: UUID())
        let first = Service(transport: transport, now: { now },
                            receiptStorage: .init(defaults: resources.defaults))
        let original = await first.results(for: [request])
        #expect(original[request]?.popularitySeeds.count == 1)
        #expect(calls == 1)

        now = observedAt.addingTimeInterval(86_399)
        let restarted = Service(transport: transport, now: { now },
                                receiptStorage: .init(defaults: resources.defaults))
        let held = await restarted.results(for: [request])
        #expect(calls == 1)
        let receipt = try #require(held[request])
        guard case .credits(let credits)? = receipt.payload else {
            Issue.record("A persisted empty-cast observation must remain successful")
            return
        }
        #expect(credits.cast.isEmpty)
        #expect(credits.crew.isEmpty)
        #expect(receipt.popularitySeeds.isEmpty)
        #expect(receipt.observedAt == observedAt)
        #expect(receipt.retryAfter == observedAt.addingTimeInterval(86_400))

        now = observedAt.addingTimeInterval(86_400)
        _ = await restarted.results(for: [request])
        #expect(calls == 2)
        let newerSource = Service.Request(key: request.key, sourceID: UUID())
        _ = await restarted.results(for: [newerSource])
        #expect(calls == 3)
    }

    @Test func successfulFullPayloadIsNotPersisted() async {
        let resources = DataSafetyResources(component: "optional-metadata-positive-restart")
        defer { try? resources.dispose() }
        var calls = 0
        let transport = Service.Transport(credits: { _ in
            calls += 1
            return .init(cast: [.init(id: 1, name: "Local", popularity: 2, character: nil, profile_path: nil)], crew: [])
        }, details: { id in
            calls += 1
            return .init(id: id, title: "Local", vote_average: 0, genres: [.init(id: 18, name: "Drama")])
        })
        let requests = [Service.Request(key: .credits(42), sourceID: UUID()),
                        Service.Request(key: .details(42), sourceID: UUID())]
        let first = Service(transport: transport, receiptStorage: .init(defaults: resources.defaults))
        _ = await first.results(for: requests)
        #expect(calls == 2)
        let restarted = Service(transport: transport, receiptStorage: .init(defaults: resources.defaults))
        _ = await restarted.results(for: requests)
        #expect(calls == 4)
    }

    @Test func barrenGoalsDetailsReceiptSurvivesRestartUntilTwentyFourHours() async throws {
        let resources = DataSafetyResources(component: "optional-metadata-details-restart")
        defer { try? resources.dispose() }
        var now = Date(timeIntervalSince1970: 2_000_000_000)
        let observedAt = now
        var calls = 0
        let transport = Service.Transport(credits: { _ in
            Issue.record("The barren-details restart must not request credits")
            throw URLError(.badServerResponse)
        }, details: { id in
            calls += 1
            return .init(id: id, title: "Payload must not persist", vote_average: 8, credits: .init(
                cast: [.init(id: 1, name: "Local actor", popularity: 9, character: nil, profile_path: nil)], crew: []
            ))
        })
        let request = Service.Request(key: .details(42), sourceID: UUID())
        let first = Service(transport: transport, now: { now },
                            receiptStorage: .init(defaults: resources.defaults))
        let original = await first.results(for: [request])
        #expect(calls == 1)
        #expect(original[request]?.popularitySeeds.count == 1)

        now = observedAt.addingTimeInterval(86_399)
        let restarted = Service(transport: transport, now: { now },
                                receiptStorage: .init(defaults: resources.defaults))
        let held = await restarted.results(for: [request])
        #expect(calls == 1)
        let receipt = try #require(held[request])
        guard case .details(let details)? = receipt.payload else {
            Issue.record("A barren-details observation must remain a neutral success")
            return
        }
        #expect(details.id == 42)
        #expect(details.title.isEmpty)
        #expect(details.vote_average == 0)
        #expect(receipt.popularitySeeds.isEmpty)
        #expect(receipt.observedAt == observedAt)
        let patch = MovieMetadataLoadedMoviePatch(details: details)
        #expect(patch.genres == nil && patch.genreIds == nil)
        #expect(patch.keywords == nil && patch.keywordIds == nil && patch.directors == nil)

        now = observedAt.addingTimeInterval(86_400)
        _ = await restarted.results(for: [request])
        #expect(calls == 2)
    }
}
