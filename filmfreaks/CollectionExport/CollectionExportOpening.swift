import Combine
import Foundation

/// Owned by one destination in one window. Construction observes the stores
/// but does not read the clock, validate the lists or start a writer.
@MainActor
final class CollectionExportOpening: ObservableObject {
    let id = UUID()
    let objectWillChange = ObservableObjectPublisher()
    let share = CollectionExportShareSession()
    private let session: CollectionExportSession
    private let queue = CollectionExportQueue()
    private let time: @MainActor () -> CollectionExportTime
    private let writer: CollectionExportWriter
    private let byteLimit: Int
    private let isShareTarget: @MainActor () -> Bool
    private let ownsTarget: @MainActor (UUID) -> Bool
    private var closed = false
    private var choice = CollectionExportOptions()
    private var output = CollectionExportFormat.json
    private var phase = CollectionExportState.unavailable
    private var prepared: CollectionExportPrepared?
    private var confirmation: UUID?
    private(set) var generation = UUID()

    init(
        movies: MovieStore, users: UserStore, groups: CloudKitGroupStore?, expected: MovieRatingWriteContext,
        time: @escaping @MainActor () -> CollectionExportTime,
        writer: CollectionExportWriter = .standard, byteLimit: Int = CollectionExportFile.defaultByteLimit,
        isShareTarget: @escaping @MainActor () -> Bool = { false },
        ownsTarget: @escaping @MainActor (UUID) -> Bool
    ) {
        self.time = time
        self.writer = writer
        self.byteLimit = byteLimit
        self.isShareTarget = isShareTarget
        self.ownsTarget = ownsTarget
        session = CollectionExportSession(movies: movies, users: users, groups: groups, expected: expected)
        session.observe(
            invalidate: { [weak self] in self?.invalidate() },
            rename: { [weak self] in self?.objectWillChange.send() }
        )
        if session.connect() { phase = .initial }
    }

    var state: CollectionExportState { authorized() ? phase : .unavailable }
    var options: CollectionExportOptions { authorized() ? choice : CollectionExportOptions() }
    var format: CollectionExportFormat { authorized() ? output : .json }
    var localGroupName: String? { authorized() ? session.groupName : nil }
    var preview: CollectionExportPreview? { authorized() ? prepared?.preview : nil }
    var isConfirmed: Bool { authorized() && confirmation == generation && prepared != nil }

    var form: CollectionExportForm? {
        guard authorized() else { return nil }
        switch phase {
        case .working, .ready, .unavailable: return nil
        case .initial, .empty, .cancelled, .failed:
            return CollectionExportForm(options: choice, format: output, canChooseMine: session.hasCurrentProfile)
        }
    }

    func choose(_ action: CollectionExportChoice, generation token: UUID) {
        guard token == generation, var next = form else { return }
        next.apply(action)
        configure(options: next.options, format: next.format, generation: token)
    }

    func configure(options: CollectionExportOptions, format: CollectionExportFormat, generation token: UUID) {
        guard accepts(token), choice != options || output != format else { return }
        retire(.initial)
        choice = options
        output = format
        objectWillChange.send()
    }

    func prepare(generation token: UUID) {
        guard accepts(token) else { return }
        switch phase {
        case .working, .ready, .unavailable: return
        case .initial, .empty, .cancelled, .failed: break
        }
        guard !choice.needsBacklogDecision else {
            retire(.failed(.backlogDecisionRequired))
            objectWillChange.send()
            return
        }
        let moment = time()
        guard accepts(token) else { return }
        guard let source = session.capture() else { return invalidate() }
        retire(.working)
        let request = CollectionExportRequest(
            openingID: id, generation: generation, options: choice, format: output
        )
        let check: @MainActor @Sendable () -> Bool = { [weak self] in
            self?.owns(request) == true
        }
        queue.submit(operation: { [writer, byteLimit] in
            try await CollectionExportPreparation.prepare(
                source: source, options: request.options, format: request.format, time: moment,
                writer: writer, byteLimit: byteLimit, isCurrent: check
            )
        }, finish: { [weak self] result in
            self?.publish(result, for: request)
        })
        objectWillChange.send()
    }

    func cancel(generation token: UUID) {
        guard accepts(token), phase == .working else { return }
        retire(.cancelled)
        objectWillChange.send()
    }

    func discard(generation token: UUID) {
        guard accepts(token) else { return }
        retire(.initial)
        objectWillChange.send()
    }

    /// Only a new explicit action can reconnect after a publication. The two
    /// original group activations must still be valid. Consent never carries over.
    func reset(generation token: UUID) {
        guard !closed, token == generation, phase == .unavailable, ownsTarget(id), session.connect() else { return }
        retire(.initial)
        objectWillChange.send()
    }

    func confirm(generation token: UUID) -> Bool {
        guard accepts(token), prepared != nil else { return false }
        if confirmation != token {
            confirmation = token
            objectWillChange.send()
        }
        return accepts(token) && confirmation == token
    }

    /// Call again at the actual point of consumption. No file is cached in a
    /// control, callback or navigation path.
    func file(generation token: UUID) -> CollectionExportFile? {
        guard accepts(token), confirmation == token else { return nil }
        return prepared?.file
    }

    /// Identify the actual prepared pair without exposing its bytes or keeping it alive.
    func shareVersion(generation token: UUID) -> ObjectIdentifier? {
        guard accepts(token), isShareTarget(), let prepared,
              case .ready(let visible) = phase, visible == prepared.preview else { return nil }
        let request = CollectionExportRequest(openingID: id, generation: token, options: choice, format: output)
        guard request.matches(visible), prepared.file.format == output.fileFormat,
              prepared.file.separator == output.separator, prepared.file.byteCount == visible.byteCount else {
            return nil
        }
        return ObjectIdentifier(prepared)
    }

    /// The share owner notifies observers once its own state is consistent as well.
    func endConfirmation(generation token: UUID, consumed: Bool) {
        guard generation == token else { return }
        confirmation = nil
        if consumed {
            retire(.initial)
            choice = CollectionExportOptions()
            output = .json
        }
    }

    func leaveTarget() { close() }

    func close() {
        guard !closed else { return }
        closed = true
        session.close()
        queue.close()
        invalidate()
    }

    #if targetEnvironment(simulator)
    var task: Task<Void, Never>? { queue.task }
    #endif

    #if DEBUG && targetEnvironment(simulator)
    func preparationLifetimeProbe() -> @MainActor () -> Bool {
        { [weak prepared = self.prepared] in prepared != nil }
    }
    #endif
}

private extension CollectionExportOpening {
    func authorized() -> Bool {
        guard !closed, phase != .unavailable, !Task.isCancelled else { return false }
        guard ownsTarget(id), session.isCurrent else {
            // Withdraw synchronously even when a non-published change is first
            // detected by a view read. Defer only the view notification.
            invalidate(notify: false)
            Task { @MainActor [weak self] in self?.objectWillChange.send() }
            return false
        }
        return true
    }

    func accepts(_ token: UUID) -> Bool {
        token == generation && authorized()
    }

    func owns(_ request: CollectionExportRequest) -> Bool {
        request.openingID == id && accepts(request.generation) && phase == .working
            && choice == request.options && output == request.format
    }

    func retire(_ next: CollectionExportState) {
        generation = UUID()
        share.invalidate()
        confirmation = nil
        prepared = nil
        phase = next
        queue.cancel()
    }

    func invalidate(notify: Bool = true) {
        session.withdraw()
        retire(.unavailable)
        choice = CollectionExportOptions()
        output = .json
        if notify { objectWillChange.send() }
    }

    func publish(_ result: CollectionExportQueue.Outcome, for request: CollectionExportRequest) {
        guard owns(request) else { return }
        switch result {
        case .success(.none):
            phase = .empty
        case .success(.some(let value)):
            guard request.matches(value.preview) else { return invalidate() }
            prepared = value
            phase = .ready(value.preview)
        case .failure(let error):
            let failure = CollectionExportState.failure(error)
            guard failure != .unavailable else { return invalidate() }
            phase = failure
        }
        objectWillChange.send()
    }
}
