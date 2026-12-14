import Foundation
import Combine

/// A window-owned, read-only projection. Stores continue to own all domain data.
@MainActor
final class ClubHomeModel: ObservableObject {
    typealias Builder = @Sendable (ClubHomeSnapshotInput) async -> ClubHomeSnapshot
    typealias Sleep = @Sendable (TimeInterval) async throws -> Void

    @Published private var appliedSnapshot: ClubHomeSnapshot?
    @Published private(set) var isBuilding = false
    #if DEBUG
    var didPublishForMeasurement: ((ClubHomeSnapshot) -> Void)?
    #endif

    private let builder: Builder
    let now: () -> Date
    let calendar: () -> Calendar
    let timeZone: () -> TimeZone
    private let sleep: Sleep
    private var generation = 0
    private var buildTask: Task<Void, Never>?
    private var boundaryTask: Task<Void, Never>?
    private var requestedContext: ClubHomeContext?
    var contextProvider: (() -> ClubHomeContext)?
    var inputProvider: (() -> ClubHomeSnapshotInput)?
    var observationTask: Task<Void, Never>?
    var observations: Set<AnyCancellable> = []
    var boundSourceIDs: [ObjectIdentifier] = []
    var personalActivationID = UUID()

    init(
        now: @escaping () -> Date = { Date() },
        calendar: @escaping () -> Calendar = { Calendar.current },
        timeZone: @escaping () -> TimeZone = { TimeZone.current },
        sleep: @escaping Sleep = { interval in
            try await Task.sleep(for: .seconds(interval))
        },
        builder: Builder? = nil
    ) {
        self.now = now
        self.calendar = calendar
        self.timeZone = timeZone
        self.sleep = sleep
        self.builder = builder ?? { ClubHomeSnapshotBuilder.build(input: $0) }
    }

    /// Reads the live identity too: a render preceding the next observer callback
    /// must never reveal the old group's or profile's result.
    var snapshot: ClubHomeSnapshot? {
        guard let appliedSnapshot else { return nil }
        let current = contextProvider?() ?? requestedContext
        guard appliedSnapshot.context == current else { return nil }
        return appliedSnapshot
    }

    @discardableResult
    func update(_ input: ClubHomeSnapshotInput) -> Task<Void, Never> {
        generation += 1
        let buildGeneration = generation
        requestedContext = input.context
        buildTask?.cancel()
        boundaryTask?.cancel()
        if appliedSnapshot?.context != input.context { appliedSnapshot = nil }
        isBuilding = true
        let builder = self.builder
        let task = Task { [weak self] in
            guard !Task.isCancelled else { return }
            let worker = Task.detached(priority: .userInitiated) { await builder(input) }
            let result = await withTaskCancellationHandler {
                await worker.value
            } onCancel: {
                worker.cancel()
            }
            guard !Task.isCancelled, let self,
                  self.generation == buildGeneration,
                  self.requestedContext == input.context,
                  result.context == input.context,
                  (self.contextProvider?() ?? input.context) == input.context else { return }
            self.appliedSnapshot = result
            self.isBuilding = false
            #if DEBUG
            self.didPublishForMeasurement?(result)
            #endif
            self.scheduleBoundary(result.nextRefreshAt, generation: buildGeneration, context: input.context)
        }
        buildTask = task
        return task
    }

    func refresh() {
        guard let inputProvider else { return }
        update(inputProvider())
    }

    /// Publisher callbacks can precede a store's didSet. Coalesce that synchronous
    /// batch, then capture one immutable set of the actual current store values.
    func sourceWillChange() {
        generation += 1
        buildTask?.cancel()
        boundaryTask?.cancel()
        observationTask?.cancel()
        observationTask = Task { [weak self] in
            await Task.yield()
            guard !Task.isCancelled else { return }
            self?.refresh()
        }
    }

    func stop() {
        generation += 1
        personalActivationID = UUID()
        buildTask?.cancel()
        boundaryTask?.cancel()
        observationTask?.cancel()
        observations.removeAll()
        boundSourceIDs = []
        contextProvider = nil
        inputProvider = nil
        requestedContext = nil
        appliedSnapshot = nil
        isBuilding = false
    }

    private func scheduleBoundary(_ date: Date, generation: Int, context: ClubHomeContext) {
        boundaryTask?.cancel()
        let interval = max(0.001, date.timeIntervalSince(now()))
        let sleep = self.sleep
        boundaryTask = Task { [weak self] in
            do { try await sleep(interval) } catch { return }
            guard !Task.isCancelled, let self, self.generation == generation,
                  self.requestedContext == context,
                  (self.contextProvider?() ?? context) == context else { return }
            self.refresh()
        }
    }
}
