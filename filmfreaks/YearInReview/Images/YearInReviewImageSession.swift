import Foundation

/// One bounded queue per opening. Cancelled workers keep their slot until they
/// really return, including during rapid scene changes and read interruptions.
@MainActor
final class YearInReviewImageSession {
    typealias Request = YearInReviewImageRequest
    typealias State = YearInReviewImageState
    typealias Notify = @MainActor @Sendable () -> Void

    private struct Job {
        let request: Request
        let month: Int?
        let context: YearInReviewImageContext
        let catalog: YearInReviewImageCatalog
        let scope: PosterImageScope
        let notify: Notify
    }

    private let client: YearInReviewImageClient
    private var plan: YearInReviewImagePlan?
    private var scope: PosterImageScope?
    private var pending: [Job] = []
    private var running: [UUID: Task<Void, Never>] = [:]
    private var consumers: [Request: UUID] = [:]
    private var results: [Request: State] = [:]
    private(set) var controlID = UUID()
    private(set) var ticket: UUID?
    var catalog: YearInReviewImageCatalog?

    #if DEBUG && targetEnvironment(simulator)
    var workers: [Task<Void, Never>] { Array(running.values) }
    #endif

    init(client: YearInReviewImageClient) {
        self.client = client
    }

    func replace(
        with next: YearInReviewImagePlan, context: YearInReviewImageContext,
        scope: PosterImageScope, notify: @escaping Notify
    ) -> UUID {
        if let ticket, plan == next, self.scope?.isCurrent() == true { return ticket }
        if self.scope?.isCurrent() == false { invalidate() }
        let id = UUID()
        ticket = id
        controlID = UUID()
        plan = next
        self.scope = scope
        pending.removeAll()

        var wanted: Set<Request> = []
        for scene in [next.current, next.next] {
            for request in scene.requests where wanted.insert(request).inserted {
                guard let catalog, consumers[request] == nil, results[request] == nil else { continue }
                pending.append(Job(request: request, month: scene.month, context: context,
                                   catalog: catalog, scope: scope, notify: notify))
            }
        }
        // A continuously admitted next image can move into the current scene.
        // Removal, even for one intermediate plan, retires that consumer forever.
        for (request, token) in consumers where !wanted.contains(request) {
            consumers[request] = nil
            running[token]?.cancel()
        }
        results = results.filter { wanted.contains($0.key) }
        pump()
        return id
    }

    func state(for request: Request, in position: YearInReviewImagePlan.Position, ticket: UUID) -> State {
        guard self.ticket == ticket, plan?.contains(request, in: position) == true else { return .empty }
        guard scope?.isCurrent() == true else {
            invalidate()
            return .empty
        }
        return results[request] ?? .loading
    }

    func invalidate() {
        controlID = UUID()
        ticket = nil
        plan = nil
        scope = nil
        pending.removeAll()
        results.removeAll()
        consumers.removeAll()
        for task in running.values { task.cancel() }
    }

    private func pump() {
        while running.count < 2, !pending.isEmpty {
            let job = pending.removeFirst()
            guard job.scope.isCurrent() else {
                invalidate()
                return
            }
            let id = UUID()
            consumers[job.request] = id
            running[id] = Task { @MainActor [weak self, client] in
                let bitmap = try? await Self.load(job, client: client)
                self?.finish(job, id: id, bitmap: bitmap)
            }
        }
    }

    private static func load(_ job: Job, client: YearInReviewImageClient) async throws -> PreparedImageBitmap? {
        guard !Task.isCancelled, job.scope.isCurrent() else { return nil }
        let context = job.context
        let filmID = job.request.filmID
        let rows = try await job.catalog.evidence(
            for: [filmID], year: context.year, perspective: context.perspective,
            memberID: context.memberID, month: job.month, personID: job.request.personID
        )
        guard !Task.isCancelled, job.scope.isCurrent(), let row = rows[filmID] else { return nil }
        return try await client.load(row, job.request.spec)
    }

    private func finish(_ job: Job, id: UUID, bitmap: PreparedImageBitmap?) {
        running[id] = nil
        defer { pump() }
        guard !Task.isCancelled, consumers[job.request] == id else { return }
        guard job.scope.isCurrent() else {
            invalidate()
            return
        }
        consumers[job.request] = nil
        results[job.request] = bitmap.map(State.ready) ?? .unavailable
        job.notify()
    }
}
