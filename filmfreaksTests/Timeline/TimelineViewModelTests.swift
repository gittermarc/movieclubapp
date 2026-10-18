import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct TimelineViewModelTests {
    private let context = MovieRatingWriteContext(groupId: "timeline-test", activationID: UUID())

    @Test func updateMoviesBuildsSnapshotWithCurrentInputs() async throws {
        let calendar = makeCalendar()
        let today = makeDate(year: 2026, month: 4, day: 8, calendar: calendar)
        let movies = [
            makeMovie(title: "Arrival", watchedDate: makeDate(year: 2026, month: 4, day: 1, calendar: calendar))
        ]

        let recorder = TimelineBuilderInvocationRecorder()

        let expectedSnapshot = TimelineSnapshot(
            availableYears: [2026],
            filteredMovies: movies,
            monthGroups: []
        )

        let viewModel = TimelineViewModel(
            initialSelectedYear: 2026,
            calendar: calendar,
            todayProvider: { today },
            snapshotBuilder: { movies, filterMode, selectedRange, selectedYear, _, _ in
                recorder.record(
                    movies: movies,
                    filterMode: filterMode,
                    selectedRange: selectedRange,
                    selectedYear: selectedYear
                )
                return expectedSnapshot
            }
        )

        viewModel.updateMovies(movies, context: context)
        try await dataSafetyEventually("The timeline snapshot was not published.") {
            viewModel.appliedContext == context && viewModel.snapshot == expectedSnapshot
        }

        let recorded = recorder.snapshot()
        #expect(recorded.movies == movies)
        #expect(recorded.filterMode == .year)
        #expect(recorded.selectedRange == .thisYear)
        #expect(recorded.selectedYear == 2026)
        #expect(viewModel.snapshot == expectedSnapshot)
    }

    @Test func updateMoviesDeduplicatesUnchangedInputsWithinSameDay() async throws {
        let calendar = makeCalendar()
        let today = makeDate(year: 2026, month: 4, day: 8, calendar: calendar)
        let movies = [
            makeMovie(title: "Arrival", watchedDate: makeDate(year: 2026, month: 4, day: 1, calendar: calendar))
        ]

        let buildCounter = LockedIntBox()

        let viewModel = TimelineViewModel(
            initialSelectedYear: 2026,
            calendar: calendar,
            todayProvider: { today },
            snapshotBuilder: { _, _, _, _, _, _ in
                buildCounter.increment()
                return TimelineSnapshot()
            }
        )

        viewModel.updateMovies(movies, context: context)
        try await dataSafetyEventually("The initial timeline build did not finish.") {
            viewModel.appliedContext == context
        }
        viewModel.updateMovies(movies, context: context)

        #expect(buildCounter.value == 1)
    }

    @Test func changingFilterInputTriggersRebuild() async throws {
        let calendar = makeCalendar()
        let today = makeDate(year: 2026, month: 4, day: 8, calendar: calendar)
        let movies = [
            makeMovie(title: "Arrival", watchedDate: makeDate(year: 2026, month: 4, day: 1, calendar: calendar))
        ]

        let buildCounter = LockedIntBox()

        let viewModel = TimelineViewModel(
            initialSelectedYear: 2026,
            calendar: calendar,
            todayProvider: { today },
            snapshotBuilder: { movies, _, _, _, _, _ in
                buildCounter.increment()
                var marker = movies[0]
                marker.title = "Build \(buildCounter.value)"
                return TimelineSnapshot(availableYears: [2026], filteredMovies: [marker], monthGroups: [])
            }
        )

        viewModel.updateMovies(movies, context: context)
        try await dataSafetyEventually("The first timeline input was not published.") {
            viewModel.snapshot.filteredMovies.first?.title == "Build 1"
        }
        viewModel.setSelectedRange(.last30)
        try await dataSafetyEventually("The changed timeline range was not published.") {
            viewModel.snapshot.filteredMovies.first?.title == "Build 2"
        }
        viewModel.setFilterMode(.range)
        try await dataSafetyEventually("The changed timeline mode was not published.") {
            viewModel.snapshot.filteredMovies.first?.title == "Build 3"
        }

        #expect(buildCounter.value == 3)
    }

    @Test func invalidSelectedYearFallsBackToFirstAvailableYear() async throws {
        let calendar = makeCalendar()
        let today = makeDate(year: 2026, month: 4, day: 8, calendar: calendar)
        let movies = [
            makeMovie(title: "Arrival", watchedDate: makeDate(year: 2025, month: 12, day: 20, calendar: calendar))
        ]

        let requestedYears = LockedIntArrayBox()

        let viewModel = TimelineViewModel(
            initialSelectedYear: 2024,
            calendar: calendar,
            todayProvider: { today },
            snapshotBuilder: { movies, filterMode, selectedRange, selectedYear, today, calendar in
                requestedYears.append(selectedYear)
                return TimelineSnapshotBuilder.build(
                    movies: movies,
                    filterMode: filterMode,
                    selectedRange: selectedRange,
                    selectedYear: selectedYear,
                    today: today,
                    calendar: calendar
                )
            }
        )

        viewModel.updateMovies(movies, context: context)
        try await dataSafetyEventually("The timeline year fallback was not published.") {
            viewModel.appliedContext == context && viewModel.selectedYear == 2026
        }

        #expect(requestedYears.values == [2024, 2026])
        #expect(viewModel.selectedYear == 2026)
        #expect(viewModel.snapshot.availableYears == [2026, 2025])
        #expect(viewModel.snapshot.filteredMovies.isEmpty)
    }

    @Test func latestUpdateWinsWhenInputsChangeQuickly() async throws {
        let calendar = makeCalendar()
        let today = makeDate(year: 2026, month: 4, day: 8, calendar: calendar)
        let oldSnapshot = TimelineSnapshot(
            availableYears: [2026],
            filteredMovies: [makeMovie(title: "Old", watchedDate: makeDate(year: 2026, month: 4, day: 1, calendar: calendar))],
            monthGroups: []
        )
        let newSnapshot = TimelineSnapshot(
            availableYears: [2026],
            filteredMovies: [makeMovie(title: "New", watchedDate: makeDate(year: 2026, month: 4, day: 2, calendar: calendar))],
            monthGroups: []
        )

        let oldBuild = SnapshotBuildTestGate()
        defer { oldBuild.release() }
        let viewModel = TimelineViewModel(
            initialSelectedYear: 2026,
            calendar: calendar,
            todayProvider: { today },
            snapshotBuilder: { movies, _, _, _, _, _ in
                if movies.contains(where: { $0.title == "Old Source" }) {
                    await oldBuild.wait()
                    return oldSnapshot
                }
                return newSnapshot
            }
        )

        viewModel.updateMovies([
            makeMovie(title: "Old Source", watchedDate: makeDate(year: 2026, month: 4, day: 1, calendar: calendar))
        ], context: context)
        try await dataSafetyEventually("The old timeline build did not reach its gate.") {
            oldBuild.isHolding
        }
        viewModel.updateMovies([
            makeMovie(title: "New Source", watchedDate: makeDate(year: 2026, month: 4, day: 2, calendar: calendar))
        ], context: context)

        try await dataSafetyEventually("The newer timeline snapshot was not published.") {
            viewModel.snapshot.filteredMovies.map(\.title) == ["New"]
        }
        oldBuild.release()
        try await dataSafetyEventually("The old timeline build did not finish after release.") {
            oldBuild.hasFinished
        }

        #expect(viewModel.snapshot.filteredMovies.map(\.title) == ["New"])
    }

    private func makeMovie(title: String, watchedDate: Date?) -> Movie {
        Movie(title: title, year: "2026", watchedDate: watchedDate)
    }

    private func makeCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private func makeDate(year: Int, month: Int, day: Int, calendar: Calendar) -> Date {
        let components = DateComponents(
            calendar: calendar,
            timeZone: calendar.timeZone,
            year: year,
            month: month,
            day: day,
            hour: 12,
            minute: 0,
            second: 0
        )
        return calendar.date(from: components) ?? .distantPast
    }

}

private final class TimelineBuilderInvocationRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var recordedMovies: [Movie] = []
    private var recordedFilterMode: TimelineFilterMode?
    private var recordedSelectedRange: TimelineTimeRange?
    private var recordedSelectedYear: Int?

    func record(
        movies: [Movie],
        filterMode: TimelineFilterMode,
        selectedRange: TimelineTimeRange,
        selectedYear: Int
    ) {
        lock.lock()
        recordedMovies = movies
        recordedFilterMode = filterMode
        recordedSelectedRange = selectedRange
        recordedSelectedYear = selectedYear
        lock.unlock()
    }

    func snapshot() -> (
        movies: [Movie],
        filterMode: TimelineFilterMode?,
        selectedRange: TimelineTimeRange?,
        selectedYear: Int?
    ) {
        lock.lock()
        defer { lock.unlock() }
        return (
            movies: recordedMovies,
            filterMode: recordedFilterMode,
            selectedRange: recordedSelectedRange,
            selectedYear: recordedSelectedYear
        )
    }
}

private final class LockedIntBox: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: Int = 0

    var value: Int {
        lock.lock()
        defer { lock.unlock() }
        return storage
    }

    func increment() {
        lock.lock()
        storage += 1
        lock.unlock()
    }
}

private final class LockedIntArrayBox: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [Int] = []

    var values: [Int] {
        lock.lock()
        defer { lock.unlock() }
        return storage
    }

    func append(_ value: Int) {
        lock.lock()
        storage.append(value)
        lock.unlock()
    }
}
