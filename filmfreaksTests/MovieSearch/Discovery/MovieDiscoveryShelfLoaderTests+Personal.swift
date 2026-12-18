import Foundation
import Testing
@testable import filmfreaks

extension MovieDiscoveryShelfLoaderTests {
    @Test func samePublicSeedsShareOnlyNeutralHitsAcrossOpposingMemberProfiles() async throws {
        typealias Club = MovieTasteClubFixture
        let watched = Club.personalHistory
        let source = try Club.source(watched)
        let jan = try #require(source.personalRecommendations(for: Club.strict.id))
        let mira = try #require(source.personalRecommendations(for: Club.generous.id))
        let a = MovieSearchDiscoveryInput.request(watched: watched, backlog: [], region: "DE",
                                                  providers: [], seedPlan: jan.plan)
        let b = MovieSearchDiscoveryInput.request(watched: watched, backlog: [], region: "DE",
                                                  providers: [], seedPlan: mira.plan)
        let transport = MovieDiscoveryLoaderTestSource()
        defer { transport.finishAll() }
        let loader = MovieDiscoveryShelfLoader(source: transport.source)
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        let key = MovieDiscoveryCacheKey.cacheKey(kind: kind, request: a)
        let response = try MovieRecommendationFixture.response([
            [MovieDiscoveryOriginFixture.hit(201, genres: [28])],
            [MovieDiscoveryOriginFixture.hit(202, genres: [18])]
        ], seeds: [11, 12])
        let first = MovieDiscoveryEventRecorder()
        let second = MovieDiscoveryEventRecorder()
        let one = await loader.events(request: a, kinds: [kind], forceRefresh: false, revalidateStale: true)
        let two = await loader.events(request: b, kinds: [kind], forceRefresh: false, revalidateStale: true)
        let janTask = Task { await first.consume(one) }
        let miraTask = Task { await second.consume(two) }
        defer { janTask.cancel(); miraTask.cancel() }
        try await movieDiscoveryEventually("Both profiles must subscribe before the local response arrives.") {
            guard transport.calls.count == 1 else { return false }
            return await loader.flights[key]?.consumers.count == 2
        }
        #expect(transport.calls[0].transport.seedIDs == [11, 12])
        let expiry = transport.date.addingTimeInterval(60)
        transport.resolve(0, result: .success(MovieDiscoveryStoredResponse(
            response: response, freshness: .fresh, freshUntil: expiry, usableUntil: expiry
        )))
        try await dataSafetyEventually("Both projections must complete independently.") {
            first.finished && second.finished
        }
        await janTask.value
        await miraTask.value
        let sharedA = try #require(first.value(kind))
        let sharedB = try #require(second.value(kind))
        #expect(sharedA.rankedRecommendations == nil)
        #expect(sharedB.rankedRecommendations == nil)
        #expect(sharedA.unfilteredResponse == response)
        #expect(sharedB.unfilteredResponse == response)
        let rowsA = try #require(sharedA.ranked(for: a, input: jan.input).rankedRecommendations)
        let rowsB = try #require(sharedB.ranked(for: b, input: mira.input).rankedRecommendations)
        #expect(rowsA.map(\.result.id) == [201, 202])
        #expect(rowsB.map(\.result.id) == [202, 201])
        let firstA = try #require(rowsA.first)
        let firstB = try #require(rowsB.first)
        let reasonA = MovieSearchClubExplanation(ranked: firstA, plan: jan.plan, perspective: .personal)
        let reasonB = MovieSearchClubExplanation(ranked: firstB, plan: mira.plan, perspective: .personal)
        #expect(reasonA.summary == "Vorgeschlagen zu „Testfilm 11“")
        #expect(reasonB.summary == "Vorgeschlagen zu „Testfilm 12“")
        #expect(reasonA.details.isEmpty && reasonB.details.isEmpty)
        #expect(firstA.testedMatches.first?.signal.audienceCount == 1)
        #expect(firstB.testedMatches.first?.signal.audienceCount == 1)
        // Both means are 7.25. For the same action hit, the genre contribution
        // is (10 or 1 minus 7.25) / 4 / 9 / 2 times 0.3.
        let positive = try #require(firstA.testedMatches.first?.points)
        let negative = try #require(rowsB.last?.testedMatches.first?.points)
        #expect(abs(positive - 11.0 / 960) < 1e-12)
        #expect(abs(negative + 25.0 / 960) < 1e-12)
        #expect(transport.calls.count == 1)
        #expect(transport.cache[kind]?.response == response)
    }

    @Test func differentPersonalSeedsKeepDistinctOriginsEvenForTheSameHit() async throws {
        typealias Club = MovieTasteClubFixture
        let watched = Club.personalHistory
        let source = try Club.source(watched)
        let jan = try #require(source.personalRecommendations(for: Club.strict.id))
        let lea = try #require(source.personalRecommendations(for: Club.frequent.id))
        let a = MovieSearchDiscoveryInput.request(watched: watched, backlog: [], region: "DE",
                                                  providers: [], seedPlan: jan.plan)
        let b = MovieSearchDiscoveryInput.request(watched: watched, backlog: [], region: "DE",
                                                  providers: [], seedPlan: lea.plan)
        let transport = MovieDiscoveryLoaderTestSource()
        defer { transport.finishAll() }
        let loader = MovieDiscoveryShelfLoader(source: transport.source)
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        let first = MovieDiscoveryEventRecorder()
        let second = MovieDiscoveryEventRecorder()
        let one = await loader.events(request: a, kinds: [kind], forceRefresh: false, revalidateStale: true)
        let two = await loader.events(request: b, kinds: [kind], forceRefresh: false, revalidateStale: true)
        let janTask = Task { await first.consume(one) }
        let leaTask = Task { await second.consume(two) }
        defer { janTask.cancel(); leaTask.cancel() }
        try await dataSafetyEventually("Different public plans require two calls.") { transport.calls.count == 2 }
        let j = try #require(transport.calls.firstIndex { $0.transport.seedIDs == [11, 12] })
        let l = try #require(transport.calls.firstIndex { $0.transport.seedIDs == [13] })
        transport.resolve(l, result: .success(transport.recommendations(seed: 13, ids: [201])))
        try await dataSafetyEventually("The second result must not release the first subscriber.") { second.finished }
        #expect(!first.finished)
        #expect(first.value(kind) == nil)
        transport.resolve(j, result: .success(transport.recommendations(seed: 11, ids: [201], additionalSeed: 12)))
        try await dataSafetyEventually("The other subscriber must receive its own source.") { first.finished }
        await janTask.value
        await leaTask.value
        let firstValue = try #require(first.value(kind))
        let secondValue = try #require(second.value(kind))
        #expect(firstValue.shelf.results.map(\.id) == [201])
        #expect(secondValue.shelf.results.map(\.id) == [201])
        #expect(firstValue.shelf.origins.map(\.seedID) == [11])
        #expect(secondValue.shelf.origins.map(\.seedID) == [13])
        #expect(firstValue.shelf.seedTitle == "Testfilm 11")
        #expect(secondValue.shelf.seedTitle == "Testfilm 13")
        #expect(transport.calls.count == 2)
    }
}
