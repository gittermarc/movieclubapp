import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct TimelineContextTests {
    @Test func displayedSnapshotIsGatedBeforeTheGroupChangeCallback() async {
        let a = context("A")
        let b = context("B")
        let movie = Movie(title: "A movie", year: "2026", watchedDate: Date())
        let model = TimelineViewModel()

        model.updateMovies([movie], context: a)
        await waitUntil { model.appliedContext == a }
        #expect(model.snapshot(for: a)?.filteredMovies.map(\.id) == [movie.id])
        #expect(model.snapshot(for: b) == nil)

        model.updateMovies([], context: b)
        #expect(model.snapshot.filteredMovies.isEmpty)
        #expect(model.snapshot(for: a) == nil)
        await waitUntil { model.appliedContext == b }
        #expect(model.snapshot(for: b)?.filteredMovies.isEmpty == true)
    }

    @Test func delayedPreviousGroupCannotReplaceTheCurrentTimeline() async {
        let a = context("A")
        let b = context("B")
        let gate = TimelineContextBuildGate()
        defer { gate.release() }
        let oldMovie = Movie(title: "Old", year: "2026", watchedDate: Date())
        let currentMovie = Movie(title: "Current", year: "2026", watchedDate: Date())
        let model = TimelineViewModel(snapshotBuilder: { movies, _, _, year, _, _ in
            if movies.first?.id == oldMovie.id { gate.wait() }
            return TimelineSnapshot(availableYears: [year], filteredMovies: movies)
        })

        model.updateMovies([oldMovie], context: a)
        await waitUntil { gate.hasStarted }
        model.updateMovies([currentMovie], context: b)
        #expect(model.snapshot(for: b) == nil)
        await waitUntil { model.appliedContext == b }
        gate.release()
        await waitUntil { gate.hasFinished }
        await Task.yield()

        #expect(model.appliedContext == b)
        #expect(model.snapshot.filteredMovies.map(\.id) == [currentMovie.id])
        #expect(model.snapshot(for: a) == nil)
    }

    @Test func reactivatingTheSameGroupRebuildsIdenticalMoviesAndKeepsDatePreferences() async {
        let firstA = context("A")
        let b = context("B")
        let secondA = context("A")
        let gate = TimelineContextBuildGate()
        let counter = TimelineContextBuildCounter()
        defer { gate.release() }
        let movie = Movie(title: "Same movie", year: "2026", watchedDate: Date())
        let model = TimelineViewModel(
            initialFilterMode: .range,
            initialSelectedRange: .last90,
            snapshotBuilder: { movies, _, _, year, _, _ in
                if counter.next() == 1 { gate.wait() }
                return TimelineSnapshot(availableYears: [year], filteredMovies: movies)
            }
        )

        model.updateMovies([movie], context: firstA)
        await waitUntil { gate.hasStarted }
        model.updateMovies([movie], context: b)
        await waitUntil { model.appliedContext == b }
        model.updateMovies([movie], context: secondA)
        #expect(model.snapshot(for: secondA) == nil)
        await waitUntil { model.appliedContext == secondA }
        gate.release()
        await waitUntil { gate.hasFinished }
        await Task.yield()

        #expect(counter.value == 3)
        #expect(model.appliedContext == secondA)
        #expect(model.snapshot(for: firstA) == nil)
        #expect(model.filterMode == .range)
        #expect(model.selectedRange == .last90)
    }

    @Test func filmNavigationIdentityIncludesTheActivationAndStableFilmID() {
        let movieID = UUID()
        let a = context("A")
        let reactivatedA = context("A")
        let first = TimelineMovieDestination(movieID: movieID, context: a)
        let same = TimelineMovieDestination(movieID: movieID, context: a)
        let reactivated = TimelineMovieDestination(movieID: movieID, context: reactivatedA)

        #expect(first == same)
        #expect(first != reactivated)
        #expect(first.movieID == movieID)
        #expect(first.context == a)
    }

    @Test func delayedCompletionChecksLiveActivationBeforeTheViewUpdatesTheModel() async {
        let a = context("A")
        let b = context("B")
        var activeContext = a
        let gate = TimelineContextBuildGate()
        defer { gate.release() }
        let movie = Movie(title: "Old activation", year: "2026", watchedDate: Date())
        let model = TimelineViewModel(snapshotBuilder: { movies, _, _, year, _, _ in
            gate.wait()
            return TimelineSnapshot(availableYears: [year], filteredMovies: movies)
        })

        model.updateMovies([movie], context: a, contextIsCurrent: { activeContext == a })
        await waitUntil { gate.hasStarted }
        activeContext = b
        gate.release()
        await waitUntil { gate.hasFinished }
        for _ in 0..<20 { await Task.yield() }

        #expect(model.appliedContext == nil)
        #expect(model.snapshot.filteredMovies.isEmpty)
        #expect(model.snapshot(for: b) == nil)
    }

    private func context(_ groupID: String) -> MovieRatingWriteContext {
        MovieRatingWriteContext(groupId: groupID, activationID: UUID())
    }

    private func waitUntil(_ predicate: () -> Bool) async {
        for _ in 0..<200 {
            if predicate() { return }
            try? await Task.sleep(nanoseconds: 5_000_000)
        }
        #expect(predicate(), "The controlled timeline build did not finish in time")
    }
}

private final class TimelineContextBuildGate: @unchecked Sendable {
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

private final class TimelineContextBuildCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0

    var value: Int {
        lock.lock()
        defer { lock.unlock() }
        return count
    }

    func next() -> Int {
        lock.lock()
        defer { lock.unlock() }
        count += 1
        return count
    }
}
