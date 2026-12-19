import Combine
import Foundation

/// One opening in one window. The stores are the same instances used by the shell.
@MainActor
final class YearInReviewModel: ObservableObject {
    private let movies: MovieStore
    private let users: UserStore
    private let expected: MovieRatingWriteContext
    private let clock: YearInReviewClock
    private let work: YearInReviewWork
    private var observation: YearInReviewObservation?
    private var closed = false
    private var day: YearInReviewMoment.Day?
    private var index: YearInReviewIndex?
    private var explicitYear: Int?
    private var fallbackFromYear: Int?
    private(set) var generation = UUID()
    private(set) var task: Task<Void, Never>?
    @Published private var phase = YearInReviewPhase.loading

    init(movies: MovieStore, users: UserStore, expected: MovieRatingWriteContext,
         clock: YearInReviewClock, work: YearInReviewWork = .local) {
        self.movies = movies
        self.users = users
        self.expected = expected
        self.clock = clock
        self.work = work
    }

    /// Reading the gate copies array references. No list equality in the view.
    var visiblePhase: YearInReviewPhase {
        guard !closed else { return .unavailable }
        guard case .ready(let value) = phase else { return phase }
        guard let source = capture(), source.scope == value.report.scope,
              source.libraryRevision == value.report.libraryRevision else { return .unavailable }
        return day == clock.read().day ? phase : .loading
    }

    var snapshot: YearInReviewSnapshot? {
        guard case .ready(let result) = visiblePhase else { return nil }
        return result
    }

    func start() {
        guard !closed else { return }
        guard observation == nil else {
            refreshTime()
            return
        }
        observation = YearInReviewObservation(movies: movies, users: users) { [weak self] in
            self?.schedule()
        }
        schedule()
    }

    func close() {
        guard !closed else { return }
        closed = true
        generation = UUID()
        observation = nil
        task?.cancel()
        task = nil
        index = nil
        phase = .unavailable
    }

    func refreshTime() {
        guard !closed, observation != nil else { return }
        if day != clock.read().day {
            schedule()
        } else if case .unavailable = phase, capture() != nil {
            schedule()
        } else if case .ready = phase, snapshot == nil {
            schedule()
        }
    }

    func retry() {
        guard !closed, observation != nil else { return }
        schedule()
    }

    func select(year: Int) {
        guard !closed, let index, index.years[year] != nil,
              let source = capture(), source.scope == index.scope,
              source.libraryRevision == index.libraryRevision, day == clock.read().day else { return }
        explicitYear = year
        if snapshot?.report.year == year, fallbackFromYear == nil { return }
        fallbackFromYear = nil
        schedule(reuse: index)
    }

    /// A menu may still hold actions from a superseded snapshot.
    func select(year: Int, generation token: UUID) {
        guard token == generation, snapshot != nil else { return }
        select(year: year)
    }

    private func capture() -> YearInReviewSource? {
        YearInReviewSource.capture(movies: movies, users: users, expected: expected,
                                   memberActivationID: users.groupActivationID)
    }

    /// Retire first, then coalesce synchronous publications in a later actor turn.
    private func schedule(reuse: YearInReviewIndex? = nil) {
        guard !closed else { return }
        task?.cancel()
        let token = UUID()
        generation = token
        index = reuse
        phase = .loading
        task = Task { @MainActor [weak self] in
            guard !Task.isCancelled, let job = self?.prepare(token) else { return }
            let result = await job.run()
            guard !Task.isCancelled else { return }
            self?.publish(result, job: job, token: token)
        }
    }

    private func prepare(_ token: UUID) -> YearInReviewJob? {
        guard token == generation, !closed else { return nil }
        let moment = clock.read()
        if day != moment.day { index = nil }
        day = moment.day
        guard let source = capture() else {
            index = nil
            phase = .unavailable
            return nil
        }
        return YearInReviewJob(source: source, moment: moment, cached: index,
                               explicitYear: explicitYear, fallbackFromYear: fallbackFromYear, work: work)
    }

    private func publish(_ result: YearInReviewResult?, job: YearInReviewJob, token: UUID) {
        guard !closed, generation == token else { return }
        guard job.moment.day == clock.read().day else {
            schedule()
            return
        }
        guard let result, job.source.isCurrent(movies: movies, users: users) else {
            index = nil
            phase = .unavailable
            return
        }
        index = result.index
        fallbackFromYear = result.snapshot.fallbackFromYear
        if fallbackFromYear != nil { explicitYear = nil }
        phase = .ready(result.snapshot)
    }
}
