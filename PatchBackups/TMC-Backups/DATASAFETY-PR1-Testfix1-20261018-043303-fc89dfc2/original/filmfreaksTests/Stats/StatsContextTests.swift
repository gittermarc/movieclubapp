import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct StatsContextTests {
    @Test func retainedDrilldownAndGenreRequestsAreInvalidAfterTheSameGroupIsReactivated() {
        let firstA = context("A")
        let nextA = context("A")
        let location = StatsScopedSelection(value: StatsDrilldown.location("Kino"), context: firstA)
        let genre = StatsScopedSelection(value: "Drama", context: firstA)
        #expect(location.isCurrent(in: firstA))
        #expect(genre.isCurrent(in: firstA))
        #expect(!location.isCurrent(in: nextA))
        #expect(!genre.isCurrent(in: nextA))
    }

    @Test func membersWaitingForTheirOwnGroupActivationCannotEnterTheNewSnapshot() {
        let context = context("B")
        let oldMember = User(name: "Old member")
        #expect(StatsViewModel.contextualUsers(
            [oldMember], userGroupId: "A", context: context
        ).isEmpty)
        #expect(StatsViewModel.contextualUsers(
            [oldMember], userGroupId: " B ", context: context
        ) == [oldMember])
        #expect(StatsViewModel.contextualUsers(
            [oldMember], userGroupId: nil,
            context: MovieRatingWriteContext(groupId: " ", activationID: UUID())
        ) == [oldMember])
    }

    @Test func renderedStatsAreEmptyBeforeTheNextGroupRefreshIsScheduled() async {
        let a = context("A")
        let b = context("B")
        let model = makeModel()
        model.update(inputs(a))
        await waitUntil { model.snapshotContext == a }

        #expect(model.snapshot(for: a).filteredMovies.count == 1)
        #expect(model.snapshot(for: b).filteredMovies.isEmpty)
        model.update(inputs(b))
        #expect(model.snapshot.filteredMovies.isEmpty)
        #expect(model.snapshot(for: a).filteredMovies.isEmpty)
        await waitUntil { model.snapshotContext == b }
    }

    @Test func delayedStatisticsCannotReturnAcrossAnABAActivation() async {
        let firstA = context("A")
        let b = context("B")
        let nextA = context("A")
        let gate = StatsContextBuildGate()
        defer { gate.release() }
        let model = StatsViewModel(
            debounceNanos: 0,
            snapshotBuilder: { input in
                if input.context == firstA { gate.wait() }
                var result = StatsSnapshot.empty
                result.filteredMovies = input.movies
                return result
            },
            actorSorter: { actors, _ in actors }
        )
        let movie = Movie(title: "Same movies", year: "2026")

        model.update(inputs(firstA, movie: movie))
        await waitUntil { gate.hasStarted }
        model.update(inputs(b, movie: movie))
        await waitUntil { model.snapshotContext == b }
        model.update(inputs(nextA, movie: movie))
        #expect(model.snapshot(for: nextA).filteredMovies.isEmpty)
        await waitUntil { model.snapshotContext == nextA }
        gate.release()
        await waitUntil { gate.hasFinished }
        await Task.yield()

        #expect(model.snapshotContext == nextA)
        #expect(model.snapshot(for: nextA).filteredMovies.map(\.id) == [movie.id])
        #expect(model.snapshot(for: firstA).filteredMovies.isEmpty)
    }

    @Test func completionChecksLiveActivationEvenBeforeTheNextUpdate() async {
        let a = context("A")
        let b = context("B")
        var activeContext = a
        let gate = StatsContextBuildGate()
        defer { gate.release() }
        let model = StatsViewModel(
            debounceNanos: 0,
            snapshotBuilder: { input in
                gate.wait()
                var result = StatsSnapshot.empty
                result.filteredMovies = input.movies
                return result
            },
            actorSorter: { actors, _ in actors }
        )
        model.update(inputs(a), contextIsCurrent: { activeContext == a })
        await waitUntil { gate.hasStarted }
        activeContext = b
        gate.release()
        await waitUntil { gate.hasFinished }
        for _ in 0..<20 { await Task.yield() }

        #expect(model.snapshotContext == nil)
        #expect(model.snapshot.filteredMovies.isEmpty)
    }

    private func context(_ group: String) -> MovieRatingWriteContext {
        MovieRatingWriteContext(groupId: group, activationID: UUID())
    }

    private func makeModel() -> StatsViewModel {
        StatsViewModel(debounceNanos: 0, snapshotBuilder: { input in
            var result = StatsSnapshot.empty
            result.filteredMovies = input.movies
            return result
        }, actorSorter: { actors, _ in actors })
    }

    private func inputs(_ context: MovieRatingWriteContext, movie: Movie? = nil) -> StatsViewModel.Inputs {
        StatsViewModel.Inputs(
            movies: [movie ?? Movie(title: "Current", year: "2026")], users: [],
            ratingDisplayMode: .ratingAverage, selectedRange: .last90,
            selectedLocationFilter: nil, context: context
        )
    }

    private func waitUntil(_ predicate: () -> Bool) async {
        for _ in 0..<200 {
            if predicate() { return }
            try? await Task.sleep(nanoseconds: 5_000_000)
        }
        #expect(predicate(), "The controlled statistics build did not finish in time")
    }
}

private final class StatsContextBuildGate: @unchecked Sendable {
    private let condition = NSCondition()
    private var started = false
    private var finished = false
    private var released = false

    var hasStarted: Bool {
        condition.lock()
        defer { condition.unlock() }
        return started
    }

    var hasFinished: Bool {
        condition.lock()
        defer { condition.unlock() }
        return finished
    }

    func wait() {
        condition.lock()
        started = true
        while !released { condition.wait() }
        finished = true
        condition.unlock()
    }

    func release() {
        condition.lock()
        released = true
        condition.broadcast()
        condition.unlock()
    }
}
