import Foundation

/// Discovery-only scheduler. Actor reentrancy permits at most two independent
/// shelf fetches; personalized seeds/fallback stay serial inside one fetch.
actor MovieDiscoveryShelfLoader {
    nonisolated struct Subscription: Sendable {
        let request: MovieDiscoveryRequest
        let continuation: AsyncStream<MovieDiscoveryShelfEvent>.Continuation
        var pending: Set<MovieDiscoveryShelfKind>
        var previous: [MovieDiscoveryShelfKind: MovieDiscoveryShelfValue] = [:]
    }

    nonisolated struct Flight: Sendable {
        let id = UUID()
        let kind: MovieDiscoveryShelfKind
        let transport: MovieDiscoveryTransport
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
            guard let transport = subscriptions[id]?.request.transport(for: kind) else { return }
            emit(.loading(kind), to: id)
            // Cache reads never wait for any shelf's network response.
            let cached = await source.read(kind, transport)
            guard let request = subscriptions[id]?.request else { return }
            if let cached, cached.response.kind == kind, !cached.isPartial {
                let projected = await cached.neutralValue(for: request)
                let date = await source.now()
                guard subscriptions[id]?.pending.contains(kind) == true else { return }
                if let value = projected.at(date) {
                    let refresh = force || (revalidateStale && value.shelf.freshness == .stale)
                    emit(.cached(value, revalidating: refresh), to: id)
                    if !refresh {
                        finish(kind: kind, consumer: id)
                        continue
                    }
                    if value.shelf.hasVisibleContent { subscriptions[id]?.previous[kind] = value }
                }
            }
            enqueue(kind: kind, transport: transport, consumer: id)
        }
    }

    private func enqueue(kind: MovieDiscoveryShelfKind, transport: MovieDiscoveryTransport, consumer: UUID) {
        guard subscriptions[consumer] != nil else { return }
        let key = MovieDiscoveryCacheKey.cacheKey(kind: kind, transport: transport)
        if flights[key] != nil {
            flights[key]?.consumers.insert(consumer)
        } else {
            flights[key] = Flight(kind: kind, transport: transport, consumers: [consumer])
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
                let result = await source.fetch(started.kind, started.transport)
                let fallback: MovieDiscoveryStoredResponse?
                if case .failure(let failure) = result, !failure.isCancellation {
                    fallback = await source.read(started.kind, started.transport)
                } else {
                    fallback = nil
                }
                complete(key: key, flightID: started.id, result: result, fallback: fallback)
            }
        }
    }

    private func complete(key: TMDbMetadataCacheKey, flightID: UUID,
                          result: Result<MovieDiscoveryStoredResponse, MovieDiscoveryShelfFailure>,
                          fallback: MovieDiscoveryStoredResponse?) {
        guard let flight = flights[key], flight.id == flightID else { return }
        flights[key] = nil
        running -= 1
        startNext()
        // A subscriber's local projection holds neither a transport slot nor
        // the loader actor. Termination during this work retires only its ID.
        let kind = flight.kind
        for id in flight.consumers {
            Task {
                guard let subscription = subscriptions[id], subscription.pending.contains(kind) else { return }
                let event = await subscription.delivery(for: kind, result: result, fallback: fallback, now: source.now)
                guard subscriptions[id]?.pending.contains(kind) == true else { return }
                emit(event, to: id)
                finish(kind: kind, consumer: id)
            }
        }
    }

    private func emit(_ event: MovieDiscoveryShelfEvent, to id: UUID) {
        subscriptions[id]?.continuation.yield(event)
    }

    private func finish(kind: MovieDiscoveryShelfKind, consumer id: UUID) {
        guard var subscription = subscriptions[id] else { return }
        subscription.pending.remove(kind)
        subscription.previous[kind] = nil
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
