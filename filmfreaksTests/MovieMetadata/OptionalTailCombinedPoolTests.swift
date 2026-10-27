import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct OptionalTailCombinedPoolTests {
    @Test func realCastAndGoalOwnersShareThreeWorkersAcrossManyMoviesAndTriggers() async throws {
        let resources = DataSafetyResources(component: "optional-tail-combined-pool")
        let probe = OptionalTailCombinedTransport()
        let service = OptionalMovieMetadataService(transport: .init(
            credits: { id in
                await probe.enter(.credits(id))
                return try #require(MovieMetadataTestFixtures.makeDetails(id: id).credits)
            },
            details: { id in
                await probe.enter(.details(id))
                return MovieMetadataTestFixtures.makeDetails(id: id)
            }
        ))
        // Thirty distinct TMDb films exceed the planning filter's separate limit;
        // additional collection UUIDs deliberately share the same endpoints.
        let movies = (0..<45).map { index in
            Movie(title: "Local film \(index)", year: "2026", tmdbId: 1000 + index % 30,
                  cast: [CastMember(personId: -1, name: "Legacy name")])
        }
        try resources.persistence.saveMoviesImmediately(movies, groupId: nil)
        try resources.persistence.saveBacklogMoviesImmediately([], groupId: nil)
        let store = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            optionalMetadataService: service, automaticallyEnrichMovieMetadata: false,
            optionalMetadataSeedSink: { _, _ in }
        ))
        defer {
            store.invalidateOptionalMovieMetadata()
            probe.releaseAll()
            try? resources.dispose()
        }
        var finished = 0
        var goalConsumersEntered = 0
        let cast = Task {
            await store.migrateCastDataIfNeeded()
            finished += 1
        }
        try await dataSafetyEventually("The cast owner did not fill the three local transport gates") {
            probe.runningCount == 3
        }
        let firstGoals = Task {
            goalConsumersEntered += 1
            await store.enrichGoalsMetadata(targets: movies, types: [.genre], isCurrent: { true })
            finished += 1
        }
        let secondGoals = Task {
            goalConsumersEntered += 1
            await store.enrichGoalsMetadata(targets: Array(movies.reversed()), types: [.genre], isCurrent: { true })
            finished += 1
        }
        let expandedGoals = Task {
            goalConsumersEntered += 1
            await store.enrichGoalsMetadata(targets: movies, types: [.genre, .keyword, .director],
                                           isCurrent: { true })
            finished += 1
        }
        try await dataSafetyEventually("Concurrent real goal consumers did not register") {
            goalConsumersEntered == 3
        }
        // An explicit duplicate owner call must join the existing finite cast run.
        let repeatedCast = Task {
            await store.migrateCastDataIfNeeded()
            finished += 1
        }
        #expect(probe.calls.values.reduce(0, +) == 3)
        #expect(probe.maximumRunning == 3)
        #expect(finished == 0)

        // Keep later workers held as well. This makes credits and details overlap
        // in real transport calls and proves their shared limit, not two limits.
        for completionCount in 1...60 {
            let previousStarted = probe.calls.values.reduce(0, +)
            try await dataSafetyEventually("A finite metadata worker was missing its local gate") {
                probe.hasWaiter
            }
            probe.releaseFirst()
            try await dataSafetyEventually("A released transport did not complete or refill its worker") {
                probe.completedCount == completionCount
                    && (probe.calls.values.reduce(0, +) > previousStarted || previousStarted == 60)
            }
            #expect(probe.runningCount <= 3)
        }
        try await dataSafetyEventually("Real metadata owners did not finish their finite snapshots") {
            finished == 5
        }
        await cast.value
        await repeatedCast.value
        await firstGoals.value
        await secondGoals.value
        await expandedGoals.value

        #expect(probe.maximumRunning == 3)
        #expect(probe.sawCreditsAndDetailsTogether)
        #expect(probe.calls.count == 60)
        #expect(probe.calls.values.allSatisfy { $0 == 1 })
        #expect(probe.runningCount == 0)
        #expect(store.movies.count == 45)
        #expect(store.movies.allSatisfy { $0.cast?.first?.personId == 100 })
        #expect(store.movies.allSatisfy { $0.genreIds == [1, 2] })
        #expect(store.movies.allSatisfy { $0.keywordIds == [10, 11] })
        #expect(store.movies.allSatisfy { $0.directors?.first?.personId == 200 })
    }
}

@MainActor
private final class OptionalTailCombinedTransport {
    typealias Key = OptionalMovieMetadataService.Key
    private(set) var calls: [Key: Int] = [:]
    private(set) var maximumRunning = 0
    private(set) var completedCount = 0
    private(set) var runningCount = 0
    private(set) var sawCreditsAndDetailsTogether = false
    private var active = Set<Key>()
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private var released = false

    var hasWaiter: Bool { !waiters.isEmpty }

    func enter(_ key: Key) async {
        calls[key, default: 0] += 1
        active.insert(key)
        runningCount += 1
        maximumRunning = max(maximumRunning, runningCount)
        let credits = active.contains { if case .credits = $0 { return true }; return false }
        let details = active.contains { if case .details = $0 { return true }; return false }
        sawCreditsAndDetailsTogether = sawCreditsAndDetailsTogether || (credits && details)
        if !released { await withCheckedContinuation { waiters.append($0) } }
        active.remove(key)
        runningCount -= 1
        completedCount += 1
    }

    func releaseFirst() {
        if !waiters.isEmpty { waiters.removeFirst().resume() }
    }

    func releaseAll() {
        released = true
        let held = waiters
        waiters.removeAll()
        for waiter in held { waiter.resume() }
    }
}
