import Foundation

/// A process-owned optional endpoint pool, separate from every domain refresh.
/// The queue stores data jobs. Only three worker Tasks can exist at a time;
/// there is no suspended Task or semaphore waiter per film.
@MainActor
final class OptionalMovieMetadataService {
    static let shared: OptionalMovieMetadataService = {
        guard DataSafetyRuntime.allowsLiveServices else { return .disabled }
        return OptionalMovieMetadataService(
            transport: .live, allowsRequests: { DataSafetyRuntime.allowsLiveServices },
            receiptStorage: OptionalMovieMetadataReceiptStorage(defaults: DataSafetyRuntime.defaults)
        )
    }()
    static let disabled = OptionalMovieMetadataService(
        transport: .init(credits: { _ in throw CancellationError() },
                         details: { _ in throw CancellationError() }),
        allowsRequests: { false }
    )

    private struct Batch {
        var remaining: Set<Request>
        var observations: [Request: Observation]
        let isCurrent: @MainActor () -> Bool
        let continuation: CheckedContinuation<[Request: Observation], Never>
    }

    private struct Flight {
        let id: UUID
        var consumers: [UUID: Set<Request>]
        var running: Bool
    }

    private let transport: Transport
    private let now: @MainActor () -> Date
    private let allowsRequests: @MainActor () -> Bool
    private let receiptStorage: OptionalMovieMetadataReceiptStorage?
    private var hasLoadedReceipts = false
    private var batches: [UUID: Batch] = [:]
    private var flights: [Key: Flight] = [:]
    private var pending: [Key] = []
    private var pendingIndex = 0
    private var runningCount = 0
    private var receipts: [Request: Observation] = [:]

    init(transport: Transport,
         now: @escaping @MainActor () -> Date = { Date() },
         allowsRequests: @escaping @MainActor () -> Bool = { true },
         receiptStorage: OptionalMovieMetadataReceiptStorage? = nil) {
        self.transport = transport
        self.now = now
        self.allowsRequests = allowsRequests
        self.receiptStorage = receiptStorage
    }

    /// One finite snapshot; later batches can join endpoint flights but never
    /// append targets to this caller. Source identity changes invalidate receipts.
    func results(for requests: [Request],
                 isCurrent: @escaping @MainActor () -> Bool = { true }) async -> [Request: Observation] {
        guard allowsRequests(), isCurrent(), !Task.isCancelled else { return [:] }
        let id = UUID()
        let instant = now()
        if !hasLoadedReceipts {
            receipts = receiptStorage?.load(at: instant) ?? [:]
            hasLoadedReceipts = true
        }
        receipts = receipts.filter { $0.value.retryAfter.map { $0 > instant } ?? false }
        var cached: [Request: Observation] = [:]
        var waiting: Set<Request> = []
        var ordered: [Request] = []
        for request in requests where request.key.movieID > 0 {
            guard cached[request] == nil, waiting.insert(request).inserted else { continue }
            if let receipt = receipts[request] {
                cached[request] = receipt
                waiting.remove(request)
            } else {
                ordered.append(request)
            }
        }
        guard !waiting.isEmpty else { return isCurrent() ? cached : [:] }
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                batches[id] = Batch(remaining: waiting, observations: cached,
                                    isCurrent: isCurrent, continuation: continuation)
                for request in ordered {
                    if var flight = flights[request.key] {
                        flight.consumers[id, default: []].insert(request)
                        flights[request.key] = flight
                    } else {
                        flights[request.key] = Flight(id: UUID(), consumers: [id: [request]], running: false)
                        pending.append(request.key)
                    }
                }
                if Task.isCancelled { finishBatch(id, publish: false) }
                pump()
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.finishBatch(id, publish: false)
                self?.pump()
            }
        }
    }

    private func finishBatch(_ id: UUID, publish: Bool) {
        guard let batch = batches.removeValue(forKey: id) else { return }
        // In-flight work remains owned until the real transport returns. A new
        // consumer can share it; an old completion cannot remove a newer flight.
        for key in Array(flights.keys) {
            flights[key]?.consumers[id] = nil
        }
        batch.continuation.resume(returning: publish ? batch.observations : [:])
    }

    private func pruneInvalidBatches() {
        for id in Array(batches.keys) {
            if !allowsRequests() || batches[id]?.isCurrent() == false {
                finishBatch(id, publish: false)
            }
        }
    }

    private func pump() {
        pruneInvalidBatches()
        while runningCount < 3, pendingIndex < pending.count {
            let key = pending[pendingIndex]
            pendingIndex += 1
            guard var flight = flights[key], !flight.running else { continue }
            guard !flight.consumers.isEmpty, allowsRequests() else {
                flights[key] = nil
                continue
            }
            flight.running = true
            flights[key] = flight
            runningCount += 1
            let flightID = flight.id
            let transport = transport
            Task { @MainActor [self] in
                pruneInvalidBatches()
                guard allowsRequests(), flights[key]?.consumers.isEmpty == false else {
                    complete(key: key, flightID: flightID, payload: nil)
                    return
                }
                let payload: Payload?
                do {
                    switch key {
                    case .credits(let id): payload = .credits(try await transport.credits(id))
                    case .details(let id): payload = .details(try await transport.details(id))
                    }
                } catch {
                    payload = nil
                }
                complete(key: key, flightID: flightID, payload: payload)
            }
        }
        if pendingIndex == pending.count {
            pending.removeAll(keepingCapacity: true)
            pendingIndex = 0
        }
    }

    private func complete(key: Key, flightID: UUID, payload: Payload?) {
        guard let flight = flights[key], flight.id == flightID, flight.running else { return }
        flights[key] = nil
        runningCount -= 1
        let instant = now()
        // A local source-specific observation is no cloud/domain queue. Errors
        // wait at least 15 minutes; all successes (including empty responses)
        // wait 24 hours. Only another external finite trigger can retry.
        let observation = Observation(payload: payload, observedAt: instant,
            retryAfter: instant.addingTimeInterval(payload == nil ? 15 * 60 : 24 * 60 * 60))
        pruneInvalidBatches()
        var recorded = false
        for (id, requests) in flight.consumers {
            guard var batch = batches[id], batch.isCurrent(), allowsRequests() else {
                finishBatch(id, publish: false)
                continue
            }
            for request in requests {
                receipts[request] = observation
                recorded = true
                batch.observations[request] = observation
                batch.remaining.remove(request)
            }
            batches[id] = batch
            if batch.remaining.isEmpty { finishBatch(id, publish: true) }
        }
        if recorded, allowsRequests() { receiptStorage?.save(receipts, at: instant) }
        pump()
    }
}
