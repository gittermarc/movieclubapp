import Foundation
import Testing
@testable import filmfreaks

struct MovieSelectionFilterTruthTests {
    @Test func runtimeBoundaryAndUnknownValuesAreExplicit() {
        let movie = Movie(title: "Local", year: "2026", tmdbId: 42)
        let state = MovieSelectionFilterState(maximumRuntimeMinutes: 120)
        for runtime in [nil, 0, -1, 120, 121] as [Int?] {
            let facts = MovieSelectionCandidateFacts(movie: movie,
                cached: .init(runtimeMinutes: runtime, status: .fresh))
            let result = MovieSelectionFilterEngine.evaluate(facts: facts, state: state)
            let expected: MovieSelectionFilterStatus = runtime == 120 ? .matching : (runtime == 121 ? .notMatching : .unknown)
            #expect(result.status == expected)
            #expect(result.reasons.count == 1)
        }
    }

    @Test func genreOrAndRuntimeAndKnownFailureDominatesUnknown() {
        let movie = Movie(title: "Example", year: "2026", genreIds: [18])
        let state = MovieSelectionFilterState(genreIDs: [28, 18], maximumRuntimeMinutes: 120)
        let match = MovieSelectionCandidateFacts(movie: movie,
            cached: .init(runtimeMinutes: 120, status: .stale, cachedAt: Date(timeIntervalSince1970: 100)))
        #expect(MovieSelectionFilterEngine.evaluate(facts: match, state: state).status == .matching)
        let tooLong = MovieSelectionCandidateFacts(movie: movie, cached: .init(runtimeMinutes: 121, status: .fresh))
        #expect(MovieSelectionFilterEngine.evaluate(facts: tooLong, state: state).status == .notMatching)
        let unknownRuntime = MovieSelectionCandidateFacts(movie: movie)
        #expect(MovieSelectionFilterEngine.evaluate(facts: unknownRuntime, state: state).status == .unknown)
        let nonGenre = MovieSelectionCandidateFacts(movie: Movie(title: "Other", year: "2026", genreIds: [35]))
        let result = MovieSelectionFilterEngine.evaluate(facts: nonGenre, state: state)
        #expect(result.status == .notMatching)
        #expect(result.reasons.count == 2)
    }

    @Test func exactNamesAreMappedButUnknownNamesNeverProveNoMatch() {
        let state = MovieSelectionFilterState(genreIDs: [35])
        let names = MovieSelectionCandidateFacts(movie: Movie(title: "No title inference", year: "2026", genres: ["  KOMÖDIE "]))
        #expect(MovieSelectionFilterEngine.evaluate(facts: names, state: state).status == .matching)
        let english = MovieSelectionCandidateFacts(movie: Movie(title: "X", year: "2026", genres: ["Comedy"]))
        #expect(MovieSelectionFilterEngine.evaluate(facts: english, state: state).status == .matching)
        let partial = MovieSelectionCandidateFacts(movie: Movie(title: "Comedy", year: "2026", genres: ["Drama", "Comedy-ish"]))
        #expect(MovieSelectionFilterEngine.evaluate(facts: partial, state: state).status == .unknown)
        let partialPositive = MovieSelectionFilterState(genreIDs: [18])
        #expect(MovieSelectionFilterEngine.evaluate(facts: partial, state: partialPositive).status == .matching)
        let primaryIDs = MovieSelectionCandidateFacts(movie: Movie(title: "X", year: "2026", genres: ["Comedy"], genreIds: [18]))
        #expect(MovieSelectionFilterEngine.evaluate(facts: primaryIDs, state: state).status == .notMatching)
        #expect(MovieSelectionGenre.id(forExactName: "Science-Fiction") == nil)
    }

    @Test func missingIDNoCriteriaFreshnessAndExplicitUnknownInclusion() {
        let movie = Movie(title: "Unknown", year: "2026")
        let facts = MovieSelectionCandidateFacts(movie: movie)
        #expect(facts.cacheStatus == .noTMDbID)
        #expect(MovieSelectionFilterEngine.evaluate(facts: facts, state: .init()).status == .matching)
        var state = MovieSelectionFilterState(genreIDs: [18], maximumRuntimeMinutes: 120)
        let unknown = MovieSelectionFilterEngine.evaluate(facts: facts, state: state)
        #expect(unknown.status == .unknown)
        #expect(!MovieSelectionFilterEngine.includes(unknown, state: state))
        state.includeUnknown = true
        #expect(MovieSelectionFilterEngine.includes(unknown, state: state))
        let expired = MovieSelectionCandidateFacts(movie: movie,
            cached: .init(genreIDs: [18], runtimeMinutes: 120, status: .expired, cachedAt: Date(timeIntervalSince1970: 100)))
        #expect(expired.runtimeMinutes == nil)
        #expect(MovieSelectionFilterEngine.evaluate(facts: expired, state: state).status == .unknown)
        let stale = MovieSelectionCandidateFacts(movie: movie,
            cached: .init(genreIDs: [18], runtimeMinutes: 120, status: .stale, cachedAt: Date(timeIntervalSince1970: 100)))
        let result = MovieSelectionFilterEngine.evaluate(facts: stale, state: state)
        #expect(result.status == .matching)
        #expect(result.freshnessDescription?.contains("keine aktuelle Netzprüfung") == true)
        #expect(result.freshnessDescription?.contains("Stand:") == true)
    }
}
