import Foundation

/// One bounded queue per opening. Cancelled workers keep their slot until they
/// really return, including during rapid scene changes and read interruptions.
@MainActor
final class YearInReviewImageSession {
    typealias Request = YearInReviewImageRequest
    typealias State = YearInReviewImageState
    typealias Notify = @MainActor @Sendable () -> Void
    private typealias Job = YearInReviewLocalImageJob

    private let client: YearInReviewImageClient
    private var plan: YearInReviewImagePlan?
    private var scope: PosterImageScope?
    private var notify: Notify?
    private var pending: [Job] = []
    private var pendingCover: (read: YearInReviewCoverRead, catalog: YearInReviewImageCatalog)?
    private var running: [UUID: Task<Void, Never>] = [:]
    private var consumers: [Request: UUID] = [:]
    private var runningPeople: [UUID: Int] = [:]
    private var results: [Request: State] = [:]
    private var missing: [Request: String] = [:]
    private var portraits: [Request: YearInReviewPortraitSource] = [:]
    private var context: YearInReviewImageContext?
    private var retained: YearInReviewPortraitPage?
    private var batch = YearInReviewPosterBatch()
    private var quizCheck = YearInReviewQuizPictureCheck.clear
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
        if let ticket, plan == next, self.context == context, self.scope?.isCurrent() == true { return ticket }
        if let previous = self.context, previous != context || self.scope?.isCurrent() == false { invalidate() }
        let id = UUID()
        ticket = id
        controlID = UUID()
        plan = next
        self.context = context
        self.scope = scope
        self.notify = notify
        pending.removeAll()
        for token in batch.active { running[token]?.cancel() }
        batch = YearInReviewPosterBatch()
        resetQuizCheck()

        if let retained, retained.context == context, scope.isCurrent() {
            for request in next.current.requests {
                if let bitmap = retained.bitmaps[request] { results[request] = .ready(bitmap) }
            }
        }
        retained = nil
        var wanted: Set<Request> = []
        for scene in [next.current, next.next] {
            for request in scene.requests where wanted.insert(request).inserted {
                guard let catalog, consumers[request] == nil, results[request] == nil else { continue }
                pending.append(Job(request: request, month: scene.month, context: context,
                                   catalog: catalog, scope: scope))
            }
        }
        // Only local work can survive promotion from a continuously admitted next scene.
        for (request, token) in consumers where !wanted.contains(request) {
            consumers[request] = nil
            running[token]?.cancel()
        }
        results = results.filter { wanted.contains($0.key) }
        missing = missing.filter { wanted.contains($0.key) }
        portraits = portraits.filter { wanted.contains($0.key) }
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

    var supportsLocalPosters: Bool { client.supportsLocalPosters }
    var isLoadingMissingPosters: Bool { batch.loading }
    var missingPosterLoadFailed: Bool { batch.failed && !batch.loading }

    func needsDistinctTitleCards(ticket: UUID) -> Bool {
        guard self.ticket == ticket, plan?.current.distinguishPosters == true else { return false }
        guard scope?.isCurrent() == true else {
            invalidate()
            return true
        }
        return quizCheck != .clear
    }

    private func resetQuizCheck() {
        if case .comparing(let id) = quizCheck { running[id]?.cancel() }
        quizCheck = plan?.current.distinguishPosters == true ? .pending : .clear
    }

    private func offers(for ticket: UUID) -> [YearInReviewImageTransfer] {
        guard self.ticket == ticket else { return [] }
        guard scope?.isCurrent() == true else {
            invalidate()
            return []
        }
        guard client.supportsPosterRequests, !batch.loading, let scene = plan?.current,
              scene.requests.allSatisfy({ results[$0] != nil }) else { return [] }
        let covers = YearInReviewPosterDownload.offers(in: scene, missing: missing)
        let faces = YearInReviewPortraitDownload.offers(
            in: scene, missing: portraits, canQueryPeople: client.supportsPersonRequests
        )
        return covers.map(YearInReviewImageTransfer.poster) + faces.map(YearInReviewImageTransfer.portrait)
    }

    func missingPersonIDs(ticket: UUID) -> [Int] {
        offers(for: ticket).compactMap { work in
            guard case .portrait(let face) = work, face.knownPath == nil else { return nil }
            return face.personID
        }
    }

    func canLoadMissingPosters(ticket: UUID) -> Bool {
        !offers(for: ticket).isEmpty
    }

    @discardableResult
    func loadMissingPosters(ticket: UUID) -> Bool {
        guard !Task.isCancelled else { return false }
        let requests = offers(for: ticket)
        guard !requests.isEmpty else { return false }
        batch = YearInReviewPosterBatch(requests)
        resetQuizCheck()
        pump()
        notify?()
        return true
    }

    /// Only for a person or film page switch in the same role. All old
    /// actions are retired, even when a new page can reuse a finished crop.
    func retireCreditPage() {
        guard let context, let scene = plan?.current, scope?.isCurrent() == true else {
            if ticket != nil { invalidate() }
            return
        }
        let page = YearInReviewPortraitPage(context: context, scene: scene, results: results)
        invalidate()
        retained = page
    }

    func invalidate() {
        controlID = UUID()
        ticket = nil
        plan = nil
        context = nil
        retained = nil
        scope = nil
        notify = nil
        pendingCover?.read.cancel()
        pendingCover = nil
        pending.removeAll()
        results.removeAll()
        missing.removeAll()
        portraits.removeAll()
        batch = YearInReviewPosterBatch()
        quizCheck = .clear
        consumers.removeAll()
        for task in running.values { task.cancel() }
    }

    func enqueueCover(_ read: YearInReviewCoverRead, catalog: YearInReviewImageCatalog) {
        guard ticket == nil, read.isCurrent() else {
            read.cancel()
            return
        }
        pendingCover?.read.cancel()
        pendingCover = (read, catalog)
        pump()
    }

    private func pump() {
        if running.count < 2, let cover = pendingCover {
            pendingCover = nil
            let id = UUID()
            running[id] = cover.read.begin(using: client, catalog: cover.catalog) { [weak self] in
                self?.running[id] = nil
                self?.pump()
            }
        }
        while running.count < 2, !pending.isEmpty || batch.loading {
            guard let scope, scope.isCurrent() else {
                invalidate()
                return
            }
            if let download = batch.next(excluding: Set(runningPeople.values)) {
                runningPeople[download.id] = download.personID
                running[download.id] = Task { @MainActor [weak self, client] in
                    let lookup = await download.fetch(using: client, scope: scope)
                    self?.finish(download, lookup: lookup)
                }
                continue
            }
            guard !pending.isEmpty else { break }
            let job = pending.removeFirst()
            let id = UUID()
            consumers[job.request] = id
            running[id] = Task { @MainActor [weak self, client] in
                let lookup = try? await job.read(using: client)
                self?.finish(job, id: id, lookup: lookup)
            }
        }
        checkQuizWhenReady()
    }

    /// Reuse prepared work, even after promotion from a non-quiz scene. A
    /// cancelled comparison keeps its original queue slot until it returns.
    private func checkQuizWhenReady() {
        guard quizCheck == .pending, running.count < 2, !batch.loading,
              let scene = plan?.current, scene.requests.allSatisfy({ results[$0] != nil }) else { return }
        guard scope?.isCurrent() == true else {
            invalidate()
            return
        }
        let pictures = scene.requests.compactMap { request -> PreparedImageBitmap? in
            guard case .ready(let bitmap)? = results[request] else { return nil }
            return bitmap
        }
        let id = UUID()
        quizCheck = .comparing(id)
        running[id] = Task { @MainActor [weak self] in
            let distinct = await YearInReviewQuizPictureCheck.canDisplay(pictures)
            self?.finishQuizCheck(id: id, distinct: distinct)
        }
    }

    private func finishQuizCheck(id: UUID, distinct: Bool) {
        running[id] = nil
        defer { pump() }
        guard !Task.isCancelled, quizCheck == .comparing(id) else { return }
        guard scope?.isCurrent() == true else {
            invalidate()
            return
        }
        quizCheck = distinct ? .clear : .useTitles
        notify?()
    }

    private func finish(_ job: Job, id: UUID, lookup: YearInReviewImageLookup?) {
        running[id] = nil
        defer { pump() }
        guard !Task.isCancelled, consumers[job.request] == id else { return }
        guard job.scope.isCurrent() else {
            invalidate()
            return
        }
        consumers[job.request] = nil
        results[job.request] = lookup?.bitmap.map(State.ready) ?? .unavailable
        missing[job.request] = lookup?.missingPoster
        portraits[job.request] = lookup?.portrait
        notify?()
    }

    private func finish(_ download: YearInReviewImageTransfer, lookup: YearInReviewImageLookup?) {
        running[download.id] = nil
        runningPeople[download.id] = nil
        defer { pump() }
        guard !Task.isCancelled, batch.finish(download.id, success: lookup?.bitmap != nil) else { return }
        guard scope?.isCurrent() == true else {
            invalidate()
            return
        }
        for request in download.receivers {
            if let bitmap = lookup?.bitmap {
                results[request] = .ready(bitmap)
                missing[request] = nil
                portraits[request] = nil
            } else if let source = lookup?.portrait, source.id == request.personID {
                portraits[request] = source
            }
        }
        notify?()
    }
}
