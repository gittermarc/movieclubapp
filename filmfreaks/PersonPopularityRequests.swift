import Foundation

extension PersonPopularityStore {
    struct Consumer {
        var remaining: Set<Int>
        let continuation: CheckedContinuation<Void, Never>
    }

    struct Flight {
        let token: UUID
        var consumers: Set<UUID>
        var running: Bool
    }

    /// Join shared per-ID work. Consumer cancellation releases only that waiter.
    func preloadPopularity(for personIds: [Int]) async {
        guard !Task.isCancelled else { return }
        let ids = Array(Set(personIds)).sorted().filter { needsRequest(for: $0) }
        guard !ids.isEmpty else { return }
        let consumerID = UUID()
        await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                consumers[consumerID] = Consumer(remaining: Set(ids), continuation: continuation)
                for id in ids {
                    if var flight = flights[id] {
                        flight.consumers.insert(consumerID)
                        flights[id] = flight
                    } else {
                        flights[id] = Flight(token: UUID(), consumers: [consumerID], running: false)
                        pending.append(id)
                    }
                }
                if Task.isCancelled { finishConsumer(consumerID) }
                pumpRequests()
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.finishConsumer(consumerID)
                self?.pumpRequests()
            }
        }
    }

    private func finishConsumer(_ consumerID: UUID) {
        guard let consumer = consumers.removeValue(forKey: consumerID) else { return }
        for id in consumer.remaining { flights[id]?.consumers.remove(consumerID) }
        consumer.continuation.resume()
    }

    private func pumpRequests() {
        while runningCount < 6, pendingIndex < pending.count {
            let id = pending[pendingIndex]
            pendingIndex += 1
            guard var flight = flights[id], !flight.running else { continue }
            guard !flight.consumers.isEmpty else { flights[id] = nil; continue }
            // A credits seed can satisfy a queued request before it starts.
            guard needsRequest(for: id) else {
                completeWaiters(for: id, flight: flight)
                flights[id] = nil
                continue
            }
            flight.running = true
            flights[id] = flight
            runningCount += 1
            let token = flight.token
            let version = versions[id]
            let startedAt = now()
            let transport = fetch
            Task { @MainActor [self] in
                guard flights[id]?.consumers.isEmpty == false, needsRequest(for: id) else {
                    completeRequest(id: id, token: token, version: version,
                                    startedAt: startedAt, value: nil, shouldRecord: false)
                    return
                }
                let value: Double?
                do {
                    let response = try await transport(id)
                    value = Self.isValid(response) ? response : nil
                } catch { value = nil }
                completeRequest(id: id, token: token, version: version,
                                startedAt: startedAt, value: value)
            }
        }
        if pendingIndex == pending.count {
            pending.removeAll(keepingCapacity: true)
            pendingIndex = 0
        }
    }

    private func completeRequest(id: Int, token: UUID, version: UUID?, startedAt: Date,
                                 value: Double?, shouldRecord: Bool = true) {
        guard let flight = flights[id], flight.token == token, flight.running else { return }
        flights[id] = nil
        runningCount -= 1
        // A newer observation accepted during this request owns its version.
        // An old detailcache supplement does not outrank a real request begun later.
        let onlyOlderObservation = records[id]?.observedAt.map { $0 < startedAt } ?? false
        if shouldRecord && (versions[id] == version || onlyOlderObservation) {
            let instant = now()
            if let value {
                publish(PopularityRecord(lastKnownPopularity: value, observedAt: instant,
                    lastFailureAt: nil), for: id)
            } else {
                publish(PopularityRecord(lastKnownPopularity: records[id]?.lastKnownPopularity,
                    observedAt: records[id]?.observedAt, lastFailureAt: instant), for: id)
            }
        }
        completeWaiters(for: id, flight: flight)
        pumpRequests()
    }

    private func completeWaiters(for id: Int, flight: Flight) {
        for consumerID in flight.consumers {
            guard var consumer = consumers[consumerID] else { continue }
            consumer.remaining.remove(id)
            consumers[consumerID] = consumer
            if consumer.remaining.isEmpty { finishConsumer(consumerID) }
        }
    }
}
