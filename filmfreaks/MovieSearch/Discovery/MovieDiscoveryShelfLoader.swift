import Foundation

/// Discovery-only scheduler. Actor reentrancy permits at most two independent
/// shelf fetches; personalized seeds/fallback stay serial inside one fetch.
actor MovieDiscoveryShelfLoader {
    nonisolated struct Subscription: Sendable {
        let request: MovieDiscoveryRequest
        let continuation: AsyncStream<MovieDiscoveryShelfEvent>.Continuation
        var pending: Set<MovieDiscoveryShelfKind>
    }

    nonisolated struct Flight: Sendable {
        let id = UUID()
        let kind: MovieDiscoveryShelfKind
        let request: MovieDiscoveryRequest
        var consumers: Set<UUID>
        var isRunning = false
    }

    let source: MovieDiscoveryShelfSource
    var subscriptions: [UUID: Subscription] = [:]
    var flights: [TMDbMetadataCacheKey: Flight] = [:]
    var queue: [TMDbMetadataCacheKey] = []
    var running = 0

    init(source: MovieDiscoveryShelfSource) { self.source = source }

    func events(request: MovieDiscoveryRequest, kinds: [MovieDiscoveryShelfKind],
                forceRefresh: Bool, revalidateStale: Bool) -> AsyncStream<MovieDiscoveryShelfEvent> {
        let requested = MovieDiscoveryShelfKind.allCases.filter { kinds.contains($0) }
        let pair = AsyncStream<MovieDiscoveryShelfEvent>.makeStream()
        guard !requested.isEmpty else {
            pair.continuation.finish()
            return pair.stream
        }
        let id = UUID()
        subscriptions[id] = Subscription(request: request, continuation: pair.continuation, pending: Set(requested))
        pair.continuation.onTermination = { [weak self] _ in
            Task { await self?.removeConsumer(id) }
        }
        Task { await readInitialValues(id: id, kinds: requested, force: forceRefresh, revalidateStale: revalidateStale) }
        return pair.stream
    }

    private func readInitialValues(id: UUID, kinds: [MovieDiscoveryShelfKind], force: Bool, revalidateStale: Bool) async {
        for kind in kinds {
            guard let subscription = subscriptions[id] else { return }
            emit(.loading(kind), to: id)
            // Cache reads never wait for any shelf's network response.
            let cached = await source.read(kind, subscription.request)
            guard subscriptions[id] != nil else { return }
            if let cached {
                let refresh = force || (revalidateStale && cached.freshness == .stale)
                emit(.cached(cached.value(for: subscription.request), revalidating: refresh), to: id)
                if !refresh {
                    finish(kind: kind, consumer: id)
                    continue
                }
            }
            enqueue(kind: kind, request: subscription.request, consumer: id)
        }
    }

    private func enqueue(kind: MovieDiscoveryShelfKind, request: MovieDiscoveryRequest, consumer: UUID) {
        guard subscriptions[consumer] != nil else { return }
        let key = MovieDiscoveryCacheKey.cacheKey(kind: kind, request: request)
        if flights[key] != nil {
            flights[key]?.consumers.insert(consumer)
        } else {
            flights[key] = Flight(kind: kind, request: request, consumers: [consumer])
            queue.append(key)
        }
        startNext()
    }

    private func startNext() {
        while running < 2, !queue.isEmpty {
            let key = queue.removeFirst()
            guard var flight = flights[key], !flight.isRunning else { continue }
            guard !flight.consumers.isEmpty else { flights[key] = nil; continue }
            flight.isRunning = true
            flights[key] = flight
            running += 1
            let started = flight
            Task {
                let result = await source.fetch(started.kind, started.request)
                await complete(key: key, flightID: started.id, result: result)
            }
        }
    }

    private func complete(key: TMDbMetadataCacheKey, flightID: UUID,
                          result: Result<MovieDiscoveryStoredResponse, MovieDiscoveryShelfFailure>) async {
        guard let flight = flights[key], flight.id == flightID else { return }
        flights[key] = nil
        running -= 1
        for id in flight.consumers {
            guard let subscription = subscriptions[id], subscription.pending.contains(flight.kind) else { continue }
            switch result {
            case .success(let response):
                emit(.loaded(response.value(for: subscription.request)), to: id)
            case .failure(let failure):
                // Re-read policy at failure time. An initially usable stale entry
                // may have expired while the transport was waiting.
                let cached = await source.read(flight.kind, subscription.request)
                guard subscriptions[id] != nil else { continue }
                emit(.failed(flight.kind, message: failure.message,
                             fallback: cached?.value(for: subscription.request)), to: id)
            }
            finish(kind: flight.kind, consumer: id)
        }
        startNext()
    }

    private func emit(_ event: MovieDiscoveryShelfEvent, to id: UUID) {
        subscriptions[id]?.continuation.yield(event)
    }

    private func finish(kind: MovieDiscoveryShelfKind, consumer id: UUID) {
        guard var subscription = subscriptions[id] else { return }
        subscription.pending.remove(kind)
        if subscription.pending.isEmpty {
            subscriptions[id] = nil
            subscription.continuation.finish()
        } else {
            subscriptions[id] = subscription
        }
    }

    private func removeConsumer(_ id: UUID) {
        subscriptions[id] = nil
        for key in Array(flights.keys) {
            flights[key]?.consumers.remove(id)
            if let flight = flights[key], flight.consumers.isEmpty, !flight.isRunning {
                flights[key] = nil
                queue.removeAll { $0 == key }
            }
        }
        // An active shared fetch keeps its slot until its actual completion,
        // even if a transport ignores cancellation. It can serve a later joiner
        // or the neutral cache; cancelling one stream never cancels another.
    }
}
