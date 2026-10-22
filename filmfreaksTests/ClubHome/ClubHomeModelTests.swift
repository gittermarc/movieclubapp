import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ClubHomeModelTests {
    @Test func lateOlderBuildCannotReplaceTheLatestInput() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let context = makeContext()
        let model = ClubHomeModel(builder: { input in
            if input.movies.first?.title == "Old" { await gate.wait() }
            return ClubHomeSnapshotBuilder.build(input: input)
        })
        defer { model.stop() }
        let oldTask = model.update(makeInput(context: context, movies: [Movie(title: "Old", year: "2026")]))
        try await dataSafetyEventually("The older Club build must reach its asynchronous gate.") { gate.isHolding }

        model.update(makeInput(context: context, movies: [Movie(title: "New", year: "2026")]))
        try await dataSafetyEventually("The latest Club input must publish.") {
            model.snapshot?.missingRatingPreview.map(\.title) == ["New"]
        }
        gate.release()
        await oldTask.value

        #expect(model.snapshot?.missingRatingPreview.map(\.title) == ["New"])
    }

    @Test func liveIdentityGateImmediatelyHidesPreviousProfileAndRemovedMembers() async throws {
        let first = makeContext()
        var liveContext = first
        let model = ClubHomeModel()
        defer { model.stop() }
        model.contextProvider = { liveContext }
        model.update(makeInput(context: first, movies: [Movie(title: "Arrival", year: "2016")]))
        try await dataSafetyEventually("The original profile snapshot must publish.") { model.snapshot != nil }

        let otherUser = User(name: "Michi")
        liveContext = makeContext(writeContext: first.writeContext, user: otherUser)
        #expect(model.snapshot == nil)

        liveContext = makeContext(writeContext: first.writeContext, user: first.personalRatingContext.selectedUser, members: [])
        #expect(model.snapshot == nil)
        model.update(makeInput(context: liveContext, movies: [Movie(title: "Arrival", year: "2016")]))
        try await dataSafetyEventually("The invalid-profile snapshot must settle without personal content.") {
            model.snapshot?.context == liveContext
        }
        #expect(model.snapshot?.missingRatingCount == 0)
        #expect(model.snapshot?.pendingResponseCount == 0)
    }

    @Test func returningToTheSameGroupStillRejectsAnEarlierActivation() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let original = makeContext()
        var liveContext = original
        let model = ClubHomeModel(builder: { input in
            if input.context.writeContext == original.writeContext { await gate.wait() }
            return ClubHomeSnapshotBuilder.build(input: input)
        })
        defer { model.stop() }
        model.contextProvider = { liveContext }
        let oldTask = model.update(makeInput(context: original, movies: [Movie(title: "Old activation", year: "2026")]))
        try await dataSafetyEventually("The initial group activation must reach its gate.") { gate.isHolding }

        liveContext = makeContext(
            writeContext: MovieRatingWriteContext(groupId: "club-b", activationID: UUID()),
            user: original.personalRatingContext.selectedUser
        )
        #expect(model.snapshot == nil)
        liveContext = makeContext(
            writeContext: MovieRatingWriteContext(groupId: "club-a", activationID: UUID()),
            user: original.personalRatingContext.selectedUser
        )
        #expect(model.snapshot == nil)
        gate.release()
        await oldTask.value
        #expect(model.snapshot == nil)

        model.update(makeInput(context: liveContext, movies: [Movie(title: "New activation", year: "2026")]))
        try await dataSafetyEventually("The new activation must publish its own projection.") {
            model.snapshot?.context == liveContext
        }
        #expect(model.snapshot?.missingRatingPreview.map(\.title) == ["New activation"])
    }

    @Test func snapshotCalculationRunsOutsideTheMainThread() async throws {
        let recorder = ClubHomeThreadRecorder()
        let model = ClubHomeModel(builder: { input in
            recorder.record()
            return ClubHomeSnapshotBuilder.build(input: input)
        })
        defer { model.stop() }
        model.update(makeInput(context: makeContext()))
        try await dataSafetyEventually("The detached Club calculation must publish.") { model.snapshot != nil }
        #expect(recorder.didRun)
        #expect(!recorder.ranOnMainThread)
    }

    @Test func stoppingSuspendedWorkPreventsAnyLatePublication() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let model = ClubHomeModel(builder: { input in
            await gate.wait()
            return ClubHomeSnapshotBuilder.build(input: input)
        })
        let oldTask = model.update(makeInput(context: makeContext()))
        try await dataSafetyEventually("The Club worker must suspend before its owner stops.") { gate.isHolding }

        model.stop()
        #expect(model.snapshot == nil)
        #expect(!model.isBuilding)
        gate.release()
        await oldTask.value
        #expect(model.snapshot == nil)
        #expect(!model.isBuilding)
    }

    @Test func aBuilderResultForAnotherContextIsNeverPublished() async throws {
        let requested = makeContext()
        let wrongInput = makeInput(context: makeContext())
        let model = ClubHomeModel(builder: { _ in ClubHomeSnapshotBuilder.build(input: wrongInput) })
        defer { model.stop() }

        await model.update(makeInput(context: requested)).value

        #expect(model.snapshot == nil)
    }

    @Test func upcomingStartUsesOneShotRefreshAndKeepsTheNightWithoutConfirmingIt() async throws {
        let clock = ClubHomeTestClock(date: date(2026, 10, 18, 12))
        let sleeper = ClubHomeBoundarySleeper()
        defer { sleeper.releaseAll() }
        let context = makeContext()
        let start = clock.date.addingTimeInterval(60)
        let event = ClubHomeMovieNightInput(
            id: UUID(), groupId: "club-a", proposedStart: start,
            proposerUserId: try #require(context.selectedUserID), proposerName: "Marc", status: .open
        )
        let model = ClubHomeModel(now: { clock.date }, sleep: { try await sleeper.wait($0) })
        defer { model.stop() }
        model.inputProvider = { makeInput(context: context, events: [event], now: clock.date) }
        model.refresh()
        try await dataSafetyEventually("The start-boundary timer must be armed once.") { sleeper.intervals.count == 1 }
        #expect(model.snapshot?.nextMovieNight?.event.status == .open)
        #expect(try #require(sleeper.intervals.first) == 60)

        clock.date = start.addingTimeInterval(0.01)
        sleeper.releaseNext()
        try await dataSafetyEventually("Crossing the proposed start must retain the bounded focus.") {
            model.snapshot?.generatedAt == clock.date && sleeper.intervals.count == 2
        }
        #expect(model.snapshot?.nextMovieNight?.event.id == event.id)
        #expect(model.snapshot?.nextMovieNight?.timing.hasReachedStart == true)
        #expect(model.snapshot?.pendingResponseCount == 0)
        #expect(event.status == .open)
        #expect(sleeper.intervals.count == 2)
    }

    @Test func midnightRebuildUsesTheNewYearAndRefreshCapturesChangedTimeZone() async throws {
        let clock = ClubHomeTestClock(date: date(2026, 12, 31, 23, 59, 50))
        let sleeper = ClubHomeBoundarySleeper()
        defer { sleeper.releaseAll() }
        let context = makeContext()
        let movie = Movie(title: "Year end", year: "2026", watchedDate: date(2026, 12, 31, 22))
        let model = ClubHomeModel(
            now: { clock.date }, calendar: { clock.calendar }, timeZone: { clock.timeZone },
            sleep: { try await sleeper.wait($0) }
        )
        defer { model.stop() }
        model.inputProvider = {
            makeInput(context: context, movies: [movie], now: clock.date, timeZone: clock.timeZone)
        }
        model.refresh()
        try await dataSafetyEventually("The local midnight timer must be armed.") { sleeper.intervals.count == 1 }
        #expect(model.snapshot?.yearlyGoal.year == 2026)
        #expect(model.snapshot?.yearlyGoal.watchedCount == 1)
        #expect(abs(try #require(sleeper.intervals.first) - 10) < 0.01)

        clock.date = date(2027, 1, 1, 0, 0, 1)
        sleeper.releaseNext()
        try await dataSafetyEventually("The midnight boundary must project the next calendar year.") {
            model.snapshot?.yearlyGoal.year == 2027 && sleeper.intervals.count == 2
        }
        #expect(model.snapshot?.yearlyGoal.watchedCount == 0)

        clock.timeZone = try #require(TimeZone(secondsFromGMT: -12 * 3_600))
        model.sourceWillChange()
        try await dataSafetyEventually("A time-zone refresh must use the newly local year.") {
            model.snapshot?.yearlyGoal.year == 2026 && sleeper.intervals.count == 3
        }
        #expect(model.snapshot?.yearlyGoal.watchedCount == 1)
        #expect(sleeper.intervals.count == 3)
    }

    private func makeContext(
        writeContext: MovieRatingWriteContext? = nil, user: User? = User(name: "Marc"), members: [User]? = nil
    ) -> ClubHomeContext {
        let write = writeContext ?? MovieRatingWriteContext(groupId: "club-a", activationID: UUID())
        let personal = ContentPersonalRatingContext(
            groupId: write.groupId, userGroupId: write.groupId, selectedUser: user,
            members: members ?? user.map { [$0] } ?? [], writeContext: write
        )
        return ClubHomeContext(writeContext: write, personalRatingContext: personal)
    }

    private func makeInput(
        context: ClubHomeContext, movies: [Movie] = [], events: [ClubHomeMovieNightInput] = [],
        now: Date = Date(timeIntervalSince1970: 1_792_324_800), timeZone: TimeZone = TimeZone(secondsFromGMT: 0)!
    ) -> ClubHomeSnapshotInput {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return ClubHomeSnapshotInput(
            context: context, movies: movies, events: events, responses: [], goalsByYear: [:],
            now: now, calendar: calendar, timeZone: timeZone
        )
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0, _ second: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))!
    }
}

@MainActor
private final class ClubHomeTestClock {
    var date: Date
    var timeZone = TimeZone(secondsFromGMT: 0)!
    var calendar: Calendar { Calendar(identifier: .gregorian) }
    init(date: Date) { self.date = date }
}

@MainActor
private final class ClubHomeBoundarySleeper {
    private(set) var intervals: [TimeInterval] = []
    private var waiters: [CheckedContinuation<Void, any Error>] = []

    func wait(_ interval: TimeInterval) async throws {
        intervals.append(interval)
        try await withCheckedThrowingContinuation { waiters.append($0) }
    }

    func releaseNext() {
        guard !waiters.isEmpty else { return }
        waiters.removeFirst().resume()
    }

    func releaseAll() {
        let current = waiters
        waiters.removeAll()
        for waiter in current { waiter.resume(throwing: CancellationError()) }
    }
}

nonisolated private final class ClubHomeThreadRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var ran = false
    private var main = false
    var didRun: Bool { lock.withLock { ran } }
    var ranOnMainThread: Bool { lock.withLock { main } }
    func record() { lock.withLock { ran = true; main = Thread.isMainThread } }
}
