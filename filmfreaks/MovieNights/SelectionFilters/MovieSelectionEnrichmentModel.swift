import Combine
import Foundation

/// One finite, explicitly requested batch belonging to one selection surface.
/// Network/cache ownership and request sharing remain in the injected actor.
@MainActor
final class MovieSelectionEnrichmentModel: ObservableObject {
    @Published private(set) var isRunning = false
    @Published private(set) var isCancelling = false
    @Published private(set) var completed = 0
    @Published private(set) var total = 0
    @Published private(set) var hasStarted = false
    @Published private(set) var results: [Int: MoviePlanningMovieResult] = [:]
    @Published private(set) var wasCancelled = false
    private(set) var attemptedIDs: Set<Int> = []
    private(set) var retriedIDs: Set<Int> = []
    private var service: MoviePlanningEnrichmentService?
    private var task: Task<Void, Never>?
    private var consumerID: UUID?
    private var currentIDs: Set<Int> = []
    private var generation = UUID()
    private let now: @Sendable () -> Date

    init(now: @escaping @Sendable () -> Date = { Date() }) { self.now = now }

    var isAvailable: Bool { service != nil }
    var failureCount: Int { results.values.filter { !$0.failures.isEmpty }.count }
    var failureMessages: [String] {
        Array(Set(results.values.flatMap { $0.failures.map(\.message) })).sorted()
    }
    var retryableIDs: [Int] {
        results.keys.sorted().filter { id in
            !retriedIDs.contains(id) && results[id]?.failures.contains(where: { $0.canRetry(at: now()) }) == true
        }
    }
    var hasRetryCandidates: Bool {
        results.contains { id, value in
            !retriedIDs.contains(id) && value.failures.contains { $0.canRetry(at: .distantFuture) }
        }
    }
    var retryAfter: Date? {
        results.values.flatMap { $0.failures.compactMap(\.retryAfter) }.filter { $0 > now() }.max()
    }

    func attach(_ value: MoviePlanningEnrichmentService?) {
        guard service !== value else { return }
        invalidate()
        service = value
        objectWillChange.send()
    }

    /// A changed source/search/filter/activation revokes UI rights synchronously.
    func invalidate() {
        cancel()
        attemptedIDs = []
        retriedIDs = []
        results = [:]
        hasStarted = false
        completed = 0
        total = 0
        wasCancelled = false
    }

    func cancel() {
        generation = UUID()
        task?.cancel()
        task = nil
        if let consumerID, let service { Task { await service.cancel(consumerID: consumerID) } }
        consumerID = nil
        attemptedIDs.subtract(currentIDs.subtracting(Set(results.keys)))
        currentIDs = []
        wasCancelled = isRunning
        isRunning = false
        isCancelling = false
    }

    /// An explicit stop in the same surface accepts the actor's final bounded
    /// snapshot, including its last one or two completed films. Scope changes
    /// still use cancel(), which revokes all late publication immediately.
    func cancelKeepingCompletedResults() {
        guard isRunning, !isCancelling, let consumerID, let service else { return }
        isCancelling = true
        Task { await service.cancel(consumerID: consumerID) }
    }

    func start(movieIDs: [Int], needs: MoviePlanningMetadataNeeds, retry: Bool = false,
               receive: @escaping @MainActor @Sendable ([Int: MoviePlanningMovieResult]) -> Void) {
        guard !isRunning, let service else { return }
        var seen = Set<Int>()
        let retryIDs = Set(retryableIDs)
        let ids = Array(movieIDs.filter { id in
            id > 0 && seen.insert(id).inserted && (retry ? retryIDs.contains(id) : !attemptedIDs.contains(id))
        }.prefix(20))
        guard !ids.isEmpty else { return }
        attemptedIDs.formUnion(ids)
        if retry { retriedIDs.formUnion(ids) }
        let token = UUID()
        let consumer = UUID()
        generation = token
        consumerID = consumer
        currentIDs = Set(ids)
        completed = 0
        total = ids.count
        isRunning = true
        isCancelling = false
        hasStarted = true
        wasCancelled = false
        task = Task { [weak self] in
            guard self?.generation == token else { return }
            if self?.isCancelling == true {
                self?.finishCancelledBeforeStart()
                return
            }
            let progress: @MainActor @Sendable (MoviePlanningBatchProgress) async -> Void = { [weak self] progress in
                guard let self, self.generation == token, !Task.isCancelled else { return }
                self.completed = progress.completed
                self.results.merge(progress.results) { _, new in new }
                receive(progress.results)
            }
            let result = await service.runBatch(movieIDs: ids, needs: needs, consumerID: consumer,
                attempt: retry ? 1 : 0, progress: progress)
            guard let self, self.generation == token, !Task.isCancelled else { return }
            self.results.merge(result.results) { _, new in new }
            receive(result.results)
            self.completed = result.results.count
            self.wasCancelled = result.cancelled
            if result.cancelled {
                self.attemptedIDs.subtract(self.currentIDs.subtracting(Set(result.results.keys)))
            }
            self.isRunning = false
            self.isCancelling = false
            self.consumerID = nil
            self.currentIDs = []
            self.task = nil
        }
    }

    private func finishCancelledBeforeStart() {
        attemptedIDs.subtract(currentIDs)
        currentIDs = []
        consumerID = nil
        completed = 0
        wasCancelled = true
        isRunning = false
        isCancelling = false
        task = nil
    }

    func waitForCurrentBatch() async { await task?.value }
}
