import Foundation

/// Only the new planning requests share this scheduler. Permits represent
/// actual unfinished transport calls, including canceled transports finishing.
actor MoviePlanningRequestBroker {
    nonisolated enum Key: Hashable, Sendable {
        case facts(Int)
        case providers(Int, String)
        case catalog(String)
    }

    nonisolated enum Value: Sendable {
        case facts(MoviePlanningFacts)
        case providers(TMDbWatchProvidersCountry?)
        case catalog([TMDbWatchProvider])
    }

    private nonisolated struct Subscriber: Sendable {
        let consumerID: UUID
        let continuation: CheckedContinuation<Value, Error>
    }

    private nonisolated struct Job: Sendable {
        let key: Key
        let operation: @Sendable () async throws -> Value
        var subscribers: [UUID: Subscriber]
        var task: Task<Void, Never>?
    }

    private let maximumConcurrentRequests: Int
    private let now: @Sendable () -> Date
    private let onSubscription: @Sendable (Key, Int) -> Void
    private var jobs: [UUID: Job] = [:]
    private var currentByKey: [Key: UUID] = [:]
    private var queue: [UUID] = []
    private var running = 0
    private var activeGenerations: [UUID: UUID] = [:]
    private var latestAdmissionOrders: [UUID: UInt64] = [:]
    private var retryNotBefore: [Key: Date] = [:]

    init(maximumConcurrentRequests: Int = 3, now: @escaping @Sendable () -> Date = { Date() },
         onSubscription: @escaping @Sendable (Key, Int) -> Void = { _, _ in }) {
        self.maximumConcurrentRequests = min(3, max(1, maximumConcurrentRequests))
        self.now = now
        self.onSubscription = onSubscription
    }

    func activate(consumerID: UUID, generation: UUID, order: UInt64 = 0) {
        if let latest = latestAdmissionOrders[consumerID], order < latest { return }
        cancel(consumerID: consumerID)
        latestAdmissionOrders[consumerID] = order
        activeGenerations[consumerID] = generation
    }

    /// A service calls this only after every overlapping run for this consumer
    /// has finished admission. A late cleanup cannot erase a newer run's guard.
    func forget(consumerID: UUID, throughOrder: UInt64) {
        guard activeGenerations[consumerID] == nil,
              let latest = latestAdmissionOrders[consumerID], latest <= throughOrder else { return }
        latestAdmissionOrders[consumerID] = nil
    }

    func request(key: Key, consumerID: UUID, generation: UUID,
                 operation: @escaping @Sendable () async throws -> Value) async throws -> Value {
        let subscriptionID = UUID()
        return try await withTaskCancellationHandler {
            try Task.checkCancellation()
            return try await withCheckedThrowingContinuation { continuation in
                guard activeGenerations[consumerID] == generation else {
                    continuation.resume(throwing: CancellationError())
                    return
                }
                let date = now()
                retryNotBefore = retryNotBefore.filter { $0.value > date }
                if let deadline = retryNotBefore[key] {
                    continuation.resume(throwing: MoviePlanningTransportError.rateLimited(
                        retryAfter: deadline.timeIntervalSince(date)))
                    return
                }
                let subscriber = Subscriber(consumerID: consumerID, continuation: continuation)
                if let jobID = currentByKey[key], var job = jobs[jobID] {
                    job.subscribers[subscriptionID] = subscriber
                    jobs[jobID] = job
                } else {
                    let jobID = UUID()
                    jobs[jobID] = Job(key: key, operation: operation,
                                      subscribers: [subscriptionID: subscriber], task: nil)
                    currentByKey[key] = jobID
                    queue.append(jobID)
                }
                onSubscription(key, subscriberCount(for: key))
                drain()
            }
        } onCancel: {
            Task { await self.cancel(subscriptionID: subscriptionID) }
        }
    }

    func cancel(consumerID: UUID, generation: UUID? = nil) {
        if let generation, activeGenerations[consumerID] != generation { return }
        activeGenerations[consumerID] = nil
        let subscriptions = jobs.values.flatMap { job in
            job.subscribers.compactMap { $0.value.consumerID == consumerID ? $0.key : nil }
        }
        for id in subscriptions { cancel(subscriptionID: id) }
    }

    /// Small diagnostic value for isolated scheduling tests; no transport or
    /// cache work is started by observing it.
    func subscriberCount(for key: Key) -> Int {
        guard let id = currentByKey[key] else { return 0 }
        return jobs[id]?.subscribers.count ?? 0
    }

    private func cancel(subscriptionID: UUID) {
        guard let jobID = jobs.first(where: { $0.value.subscribers[subscriptionID] != nil })?.key,
              var job = jobs[jobID], let subscriber = job.subscribers.removeValue(forKey: subscriptionID) else { return }
        subscriber.continuation.resume(throwing: CancellationError())
        if job.subscribers.isEmpty {
            if currentByKey[job.key] == jobID { currentByKey[job.key] = nil }
            if let task = job.task {
                jobs[jobID] = job
                task.cancel()
                // The slot stays occupied until finish, even if a transport
                // ignores cancellation and a new consumer requests this key.
            } else {
                jobs[jobID] = nil
                queue.removeAll { $0 == jobID }
            }
        } else {
            jobs[jobID] = job
        }
        drain()
    }

    private func drain() {
        while running < maximumConcurrentRequests, !queue.isEmpty {
            let jobID = queue.removeFirst()
            guard var job = jobs[jobID], !job.subscribers.isEmpty else { continue }
            running += 1
            let operation = job.operation
            job.task = Task {
                let result: Result<Value, Error>
                do { result = .success(try await operation()) }
                catch { result = .failure(error) }
                self.finish(jobID: jobID, result: result)
            }
            jobs[jobID] = job
        }
    }

    private func finish(jobID: UUID, result: Result<Value, Error>) {
        guard let job = jobs.removeValue(forKey: jobID) else { return }
        running -= 1
        if currentByKey[job.key] == jobID { currentByKey[job.key] = nil }
        if case .failure(let error) = result,
           let transportError = error as? MoviePlanningTransportError,
           case .rateLimited(let seconds) = transportError,
           let seconds, seconds > 0 {
            retryNotBefore[job.key] = now().addingTimeInterval(seconds)
        }
        for subscriber in job.subscribers.values { subscriber.continuation.resume(with: result) }
        drain()
    }
}
