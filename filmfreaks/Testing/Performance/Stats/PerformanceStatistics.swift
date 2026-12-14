#if DEBUG
import Dispatch
import Foundation

/// One accepted, unfiltered StatsView update per measured shell process.
/// Only the optional preload waits for the UI test. Local publication is real.
@MainActor
final class PerformanceStatistics: StatsUpdateObserver {
    var onPending: (() -> Void)?
    var onError: ((String) -> Void)?

    private let people: PersonPopularityStore
    private let expectation: PerformanceStatsExpectation
    private let gate = AsyncStream<Void>.makeStream()
    private weak var model: StatsViewModel?
    private var generation: Int?
    private var start: UInt64?
    private var local: UInt64?
    private var waiting: UInt64?
    private var released: UInt64?
    private var end: UInt64?
    private var calls = 0
    private var selectedIDs: [Int] = []
    private var failure: Failure?

    init(fails: Bool, defaults: UserDefaults, context: MovieRatingWriteContext, watchedCount: Int) {
        expectation = PerformanceStatsExpectation(context: context, watchedCount: watchedCount, fails: fails)
        people = PersonPopularityStore(defaults: defaults, now: { AppShellUITestClubData.now }, fetch: { id in
            if fails { throw URLError(.notConnectedToInternet) }
            return Double(id % 997)
        })
    }

    deinit { gate.continuation.finish() }

    func makeModel() -> StatsViewModel {
        if let model { return model }
        let client = StatsPopularityClient.using(people)
        let stream = gate.stream
        let measured = StatsPopularityClient(snapshot: client.snapshot, preload: { [weak self] ids in
            guard self?.hold(ids) == true else { throw CancellationError() }
            // AsyncStream also wakes a cancelled reader, including superseded input.
            for await _ in stream {}
            try Task.checkCancellation()
            guard self?.released != nil, self?.failure == nil else { throw CancellationError() }
            return try await client.preload(ids)
        })
        let model = StatsViewModel(popularityClient: measured)
        model.updateObserver = self
        self.model = model
        return model
    }

    func acceptedUpdate(generation: Int) {
        guard start == nil else {
            reject("Eine neue Statistikgeneration hat die Messung abgelöst.")
            return
        }
        start = DispatchTime.now().uptimeNanoseconds
        self.generation = generation
    }

    func publishedLocal(generation: Int) {
        guard generation == self.generation, local == nil else { return }
        local = DispatchTime.now().uptimeNanoseconds
    }

    func finishedUpdate(generation: Int) {
        guard generation == self.generation else { return }
        end = DispatchTime.now().uptimeNanoseconds
        if released == nil { reject("Statistik vor dem kontrollierten Nachlauf beendet.") }
    }

    private func hold(_ ids: [Int]) -> Bool {
        calls += 1
        guard failure == nil, calls == 1, local != nil, people.records.isEmpty,
              !ids.isEmpty, ids.allSatisfy({ $0 > 0 }), let model,
              expectation.matches(model, generation: generation, phase: .loading) else {
            reject("Die lokale Statistik oder der Ausgangszustand der Personendaten ist ungültig.")
            return false
        }
        selectedIDs = ids
        waiting = DispatchTime.now().uptimeNanoseconds
        onPending?()
        return true
    }

    func finish() async throws -> [String: Double] {
        guard failure == nil, released == nil, let start, let local, let waiting,
              let model, let task = model.updateTask,
              expectation.matches(model, generation: generation, phase: .loading) else {
            throw reject("Kein aktueller, angehaltener Statistikauftrag.")
        }
        let release = DispatchTime.now().uptimeNanoseconds
        released = release
        gate.continuation.finish()
        await task.value
        try Task.checkCancellation()
        guard failure == nil, let end, !task.isCancelled,
              expectation.matches(model, generation: generation, phase: expectation.finalPhase),
              expectation.hasRecords(people, for: selectedIDs) else {
            throw reject("Der optionale Statistikabschluss ist unvollständig oder überholt.")
        }
        return [
            "statsLocalMS": Double(local - start) / 1_000_000,
            "statsOptionalMS": Double(end - waiting) / 1_000_000,
            "optionalWaitMS": Double(release - waiting) / 1_000_000,
            "statsOptionalActiveMS": Double(end - release) / 1_000_000,
            "optionalCalls": Double(calls),
            "optionalPeople": Double(selectedIDs.count),
            "statsMovies": Double(model.snapshot.filteredMovies.count)
        ]
    }

    private nonisolated struct Failure: LocalizedError {
        let errorDescription: String?
    }

    @discardableResult
    private func reject(_ message: String) -> Failure {
        if let failure { return failure }
        let error = Failure(errorDescription: message)
        failure = error
        gate.continuation.finish()
        onError?(message)
        return error
    }
}
#endif
