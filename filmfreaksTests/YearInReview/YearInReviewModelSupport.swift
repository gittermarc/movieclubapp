#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Real, isolated stores. A window gets a new owner, never a new domain store.
@MainActor
final class YearInReviewModelSetup {
    typealias Club = YearInReviewHistory

    let rig: YearInReviewStoreSetup
    var movies: MovieStore { rig.movies }
    var users: UserStore { rig.users }
    var zone: TimeZone
    var now: Date {
        get { rig.fixture.clock.now }
        set { rig.fixture.clock.now = newValue }
    }

    init(history: Bool = true, pendingSync: Bool = false) throws {
        zone = try #require(TimeZone(secondsFromGMT: 0))
        rig = try YearInReviewStoreSetup(pendingSync: pendingSync)
        if history {
            let group = movies.currentGroupId
            movies.movies = Club.watched.map { film in
                var copy = film
                copy.groupId = group
                return copy
            }
            users.users = Club.members
        }
    }

    func owner(work: YearInReviewWork = .local) -> YearInReviewModel {
        let clock = YearInReviewClock {
            YearInReviewMoment(now: self.now, timeZone: self.zone, locale: Locale(identifier: "de_DE"))
        }
        return YearInReviewModel(movies: movies, users: users, expected: movies.ratingWriteContext,
                                 clock: clock, work: work)
    }

    /// The cache loader runs with the same write suppression as a local group load.
    func reload() {
        let applying = movies.isApplyingCloudUpdate
        movies.isApplyingCloudUpdate = true
        defer { movies.isApplyingCloudUpdate = applying }
        movies.loadMovieCaches(groupId: movies.currentGroupId)
    }
}

/// Hold a fully computed value. The suspended builder returns it even after cancellation.
@MainActor
struct YearInReviewBuildProbe {
    let indexes = TestEventCounter()
    let reports = TestEventCounter()

    func work(
        holdIndex: SnapshotBuildTestGate? = nil, holdReport: SnapshotBuildTestGate? = nil,
        onlyForYear: Int? = nil
    ) -> YearInReviewWork {
        let indexCount = indexes
        let reportCount = reports
        return YearInReviewWork(index: { source, calendar in
            indexCount.increment()
            let index = source.index(calendar: calendar)
            await holdIndex?.holdFirstBuild()
            return index
        }, report: { index, year in
            reportCount.increment()
            let report = YearInReviewClubCalculator.calculate(index: index, year: year)
            if onlyForYear == nil || year == onlyForYear {
                await holdReport?.holdFirstBuild()
            }
            return report
        })
    }
}

@MainActor
extension YearInReviewModel {
    func finishedSnapshot() async throws -> YearInReviewSnapshot {
        await task?.value
        let result = try #require(snapshot)
        #expect(visiblePhase == .ready(result))
        return result
    }
}
#endif
