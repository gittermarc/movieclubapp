#if DEBUG && targetEnvironment(simulator)
import Dispatch
import Foundation
import Synchronization

/// One meter per measured opening. Only scalar evidence crosses back from
/// detached jobs. Timing the first index excludes the checks on its result.
nonisolated final class YearReviewMeasurementMeter: Sendable {
    nonisolated struct Facts: Sendable {
        let watched: Int
        let dated: Int
        let current: Int
        let previous: Int
        let years: Int
        let future: Int

        init(_ index: YearInReviewIndex) {
            watched = index.films.count
            dated = watched - index.undatedFilmIDs.count
            current = index.years[2030]?.filmIDs.count ?? 0
            previous = index.years[2029]?.filmIDs.count ?? 0
            years = index.years.count
            future = index.futureFilmIDs.count
        }
    }

    nonisolated struct Reading: Sendable, Equatable {
        var indexBuilds = 0
        var clubRuns = 0
        var personalRuns = 0
        var renderRuns = 0
        var sourceCalls = 0
    }

    private nonisolated struct State: Sendable {
        var reading = Reading()
        var firstMS: Double?
        var latest: Facts?
    }

    private let state = Mutex(State())

    static func now() -> UInt64 { DispatchTime.now().uptimeNanoseconds }

    static func elapsed(_ start: UInt64) -> Double {
        Double(now() - start) / 1_000_000
    }

    var reading: Reading { state.withLock { $0.reading } }
    var facts: Facts? { state.withLock { $0.latest } }
    var indexMS: Double? { state.withLock { $0.firstMS } }

    func sourceAttempt() { state.withLock { $0.reading.sourceCalls += 1 } }

    var work: YearInReviewWork {
        YearInReviewWork(index: { [self] source, calendar in
            state.withLock { $0.reading.indexBuilds += 1 }
            let start = Self.now()
            let result = await YearInReviewWork.local.index(source, calendar)
            let duration = Self.elapsed(start)
            state.withLock { snapshot in
                if snapshot.firstMS == nil { snapshot.firstMS = duration }
                snapshot.latest = result.map { Facts($0) }
            }
            return result
        }, report: { [self] index, year in
            state.withLock { $0.reading.clubRuns += 1 }
            return await YearInReviewWork.local.report(index, year)
        }, personal: { [self] index, year, member in
            state.withLock { $0.reading.personalRuns += 1 }
            return await YearInReviewWork.local.personal(index, year, member)
        })
    }

    var renderer: YearInReviewPreviewRenderer {
        YearInReviewPreviewRenderer { [self] content, version, cover, geometry in
            guard cover == nil, geometry == .card else { throw YearInReviewPreviewError.unavailable }
            state.withLock { $0.reading.renderRuns += 1 }
            return try await YearInReviewPreviewRenderer.local.render(content, version, geometry: geometry)
        }
    }
}
#endif
