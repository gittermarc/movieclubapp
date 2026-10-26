import Foundation
import Testing
@testable import filmfreaks

struct MovieSelectionStreamingTruthTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func providersAndOfferTypesAreOrAndDimensionsRemainAnd() {
        let providers = makeProviders(flatrate: [8], free: [9], rent: [10], buy: [11])
        var state = makeState(ids: [8, 999], types: [.flatrate, .ads])
        let facts = makeFacts()
        #expect(evaluate(facts, state, providers) == .matching)
        state.streaming.providerIDs = [999, 9]
        #expect(evaluate(facts, state, providers) == .notMatching)
        state.streaming.offerTypes.insert(.free)
        #expect(evaluate(facts, state, providers) == .matching)

        state.genreIDs = [28, 18]
        state.maximumRuntimeMinutes = 120
        #expect(evaluate(facts, state, providers) == .matching)
        state.genreIDs = [28]
        #expect(evaluate(facts, state, providers) == .notMatching)
        state.genreIDs = [18]
        state.maximumRuntimeMinutes = 119
        #expect(evaluate(facts, state, providers) == .notMatching)
    }

    @Test func rentAndBuyRequireAnExplicitOfferType() {
        let providers = makeProviders(rent: [8], buy: [9])
        var state = makeState(ids: [8, 9])
        #expect(state.streaming.offerTypes == [.flatrate, .free, .ads])
        #expect(evaluate(makeFacts(), state, providers) == .notMatching)
        state.streaming.offerTypes.insert(.rent)
        #expect(evaluate(makeFacts(), state, providers) == .matching)
        state.streaming.providerIDs = [9]
        #expect(evaluate(makeFacts(), state, providers) == .notMatching)
        state.streaming.offerTypes.insert(.buy)
        #expect(evaluate(makeFacts(), state, providers) == .matching)
    }

    @Test func exactCountryAndCurrentExpiryAreRequiredAtEveryDecision() {
        let state = makeState(ids: [8])
        let providers = makeProviders(flatrate: [8])
        #expect(evaluate(makeFacts(), state, providers) == .matching)
        var otherCountry = state
        otherCountry.streaming.regionCode = "AT"
        #expect(evaluate(makeFacts(), otherCountry, providers) == .unknown)
        let later = now.addingTimeInterval(TMDbMetadataCachePolicy.watchProviders.freshDuration + 1)
        #expect(MovieSelectionFilterEngine.status(facts: makeFacts(), state: state,
            providers: providers, now: later) == .unknown)
        let explanation = MovieSelectionFilterEngine.evaluate(facts: makeFacts(), state: state,
            providers: providers, now: later)
        #expect(explanation.reasons.contains { $0.contains("zuletzt bekannt") })
        #expect(explanation.freshnessDescription?.contains("Deutschland") == true)
        #expect(explanation.freshnessDescription?.contains("Stand:") == true)
    }

    @Test func freshNegativeIsDifferentFromStaleLegacyErrorAndMissingID() {
        let state = makeState(ids: [8])
        let empty = MovieSelectionProviderFacts(regionCode: "DE",
            result: .confirmed(nil, status: .fresh, cachedAt: now))
        #expect(evaluate(makeFacts(), state, empty) == .notMatching)
        let later = now.addingTimeInterval(TMDbMetadataCachePolicy.negativeWatchProviders.freshDuration + 1)
        #expect(MovieSelectionFilterEngine.status(facts: makeFacts(), state: state,
            providers: empty, now: later) == .unknown)
        for status in [MovieSelectionCacheStatus.stale, .expired, .missing, .failed, .unavailable] {
            let unknown = MovieSelectionProviderFacts(regionCode: "DE",
                result: .init(country: nil, outcome: .unknown, status: status, cachedAt: now))
            #expect(evaluate(makeFacts(), state, unknown) == .unknown)
        }
        let legacyNegative = MovieSelectionProviderFacts(regionCode: "DE",
            result: .init(country: nil, outcome: .unknown, status: .fresh, cachedAt: now))
        #expect(evaluate(makeFacts(), state, legacyNegative) == .unknown)
        let stalePositive = MovieSelectionProviderFacts(regionCode: "DE",
            result: .confirmed(makeProviders(flatrate: [8]).result.country, status: .stale, cachedAt: now))
        #expect(evaluate(makeFacts(), state, stalePositive) == .unknown)
        #expect(stalePositive.explanation(for: state.streaming, now: now).contains("zuletzt bekannt"))
        let noID = MovieSelectionCandidateFacts(movie: Movie(title: "Local only", year: "2026", genreIds: [18]))
        #expect(evaluate(noID, state, makeProviders(flatrate: [8])) == .unknown)
    }

    @Test func activeEmptyInvalidSelectionCannotBecomeAnUnrestrictedPool() {
        var state = makeState(ids: [])
        state.includeUnknown = true
        let result = MovieSelectionFilterEngine.evaluate(facts: makeFacts(), state: state, now: now)
        #expect(state.isActive)
        #expect(state.validationMessage?.contains("Streaminganbieter") == true)
        #expect(!MovieSelectionFilterEngine.includes(result, state: state))
        state.streaming.providerIDs = [8]
        state.streaming.offerTypes = []
        #expect(state.validationMessage?.contains("Angebotsart") == true)
        for region in ["", "ZZ", "12", "DEU"] {
            state.streaming.regionCode = region
            #expect(state.streaming.normalizedRegionCode == nil)
            #expect(state.validationMessage != nil)
        }
        state.streaming.enabled = false
        #expect(state.validationMessage == nil)
        #expect(MovieSelectionFilterEngine.status(facts: makeFacts(), state: state) == .matching)
    }

    @Test func selectedUnknownsRemainExplicitAndNoCatalogCanProveAnOffer() {
        var state = makeState(ids: [8])
        let result = MovieSelectionFilterEngine.evaluate(facts: makeFacts(), state: state, now: now)
        #expect(result.status == .unknown)
        #expect(!MovieSelectionFilterEngine.includes(result, state: state))
        state.includeUnknown = true
        #expect(MovieSelectionFilterEngine.includes(result, state: state))
        #expect(state.summary.contains("Ungeprüfte einbezogen"))
        let linkOnly = MovieSelectionProviderFacts(regionCode: "DE", result: .confirmed(
            .init(link: "https://www.themoviedb.org/movie/42/watch", flatrate: [], ads: nil,
                  free: nil, rent: nil, buy: nil), status: .fresh, cachedAt: now))
        #expect(evaluate(makeFacts(), state, linkOnly) == .notMatching)
        #expect(linkOnly.sourceURL?.absoluteString == "https://www.themoviedb.org/movie/42/watch")
    }

    private func makeState(ids: Set<Int>, types: Set<MovieSelectionOfferType> = [.flatrate, .free, .ads]) -> MovieSelectionFilterState {
        .init(streaming: .init(enabled: true, regionCode: "de", providerIDs: ids, offerTypes: types))
    }

    private func makeFacts() -> MovieSelectionCandidateFacts {
        .init(movie: Movie(title: "A film", year: "2026", tmdbId: 42, genreIds: [18]),
              cached: .init(runtimeMinutes: 120, status: .fresh, cachedAt: now))
    }

    private func makeProviders(flatrate: [Int] = [], free: [Int] = [], rent: [Int] = [], buy: [Int] = []) -> MovieSelectionProviderFacts {
        let country = TMDbWatchProvidersCountry(link: nil, flatrate: flatrate.map(provider),
            ads: nil, free: free.map(provider), rent: rent.map(provider), buy: buy.map(provider))
        return .init(regionCode: "DE", result: .confirmed(country, status: .fresh, cachedAt: now))
    }

    private func provider(_ id: Int) -> TMDbWatchProvider {
        .init(provider_id: id, provider_name: "Provider \(id)", logo_path: nil, display_priority: nil)
    }

    private func evaluate(_ facts: MovieSelectionCandidateFacts, _ state: MovieSelectionFilterState,
                          _ providers: MovieSelectionProviderFacts) -> MovieSelectionFilterStatus {
        let fast = MovieSelectionFilterEngine.status(facts: facts, state: state, providers: providers, now: now)
        let detailed = MovieSelectionFilterEngine.evaluate(facts: facts, state: state, providers: providers, now: now)
        #expect(fast == detailed.status)
        return fast
    }
}
