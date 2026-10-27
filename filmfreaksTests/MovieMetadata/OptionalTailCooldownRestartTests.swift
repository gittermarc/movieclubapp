import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct OptionalTailCooldownRestartTests {
    @Test(arguments: [false, true])
    func actualStoreRecreationKeepsNegativeCooldownUntilANewEligibleTrigger(failure: Bool) async throws {
        let resources = DataSafetyResources(component: "optional-tail-relaunch-cooldown")
        defer { try? resources.dispose() }
        let movie = Movie(title: "Legacy", year: "1999", tmdbId: 42,
                          cast: [CastMember(personId: -1, name: "Legacy name")])
        resources.defaults.set("a", forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        try resources.persistence.saveMoviesImmediately([movie], groupId: "a")
        try resources.persistence.saveBacklogMoviesImmediately([], groupId: "a")
        let probe = OptionalTailRestartProbe(failure: failure)
        func makeStore() -> MovieStore {
            let service = OptionalMovieMetadataService(
                transport: .init(credits: { try probe.credits($0) }, details: { _ in throw CancellationError() }),
                now: { probe.now },
                receiptStorage: OptionalMovieMetadataReceiptStorage(defaults: resources.defaults)
            )
            return MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
                persistence: resources.persistence, defaults: resources.defaults,
                networkIsAvailable: { false }, automaticallyStartCloudSync: false,
                optionalMetadataService: service, automaticallyEnrichMovieMetadata: false,
                optionalMetadataSeedSink: { _, _ in }
            ))
        }
        let first = makeStore()
        defer { first.invalidateOptionalMovieMetadata() }
        await first.migrateCastDataIfNeeded()
        let sourceID = first.optionalMetadataSourceID(movieID: movie.id, isBacklog: false)
        #expect(probe.calls == 1)
        #expect(first.movies == [movie])

        let relaunched = makeStore()
        defer { relaunched.invalidateOptionalMovieMetadata() }
        #expect(relaunched.ratingWriteContext != first.ratingWriteContext)
        #expect(relaunched.optionalMetadataSourceID(movieID: movie.id, isBacklog: false) == sourceID)
        await relaunched.migrateCastDataIfNeeded()
        #expect(probe.calls == 1)
        let delay: TimeInterval = failure ? 15 * 60 : 24 * 60 * 60
        probe.now.addTimeInterval(delay - 1)
        let secondRelaunch = makeStore()
        defer { secondRelaunch.invalidateOptionalMovieMetadata() }
        await secondRelaunch.migrateCastDataIfNeeded()
        #expect(probe.calls == 1)
        #expect(secondRelaunch.movies == [movie])
        probe.now.addTimeInterval(1)
        #expect(probe.calls == 1)
        await secondRelaunch.migrateCastDataIfNeeded()
        #expect(probe.calls == 2)
        #expect(secondRelaunch.movies == [movie])
    }
}

@MainActor
private final class OptionalTailRestartProbe {
    var now = Date(timeIntervalSince1970: 10_000)
    let failure: Bool
    private(set) var calls = 0

    init(failure: Bool) { self.failure = failure }
    func credits(_ id: Int) throws -> TMDbCredits {
        calls += 1
        if failure { throw URLError(.notConnectedToInternet) }
        return TMDbCredits(cast: [], crew: [])
    }
}
