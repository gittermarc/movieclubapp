import Combine
import Foundation

/// One owner across windows. A caller passes the context captured at the point
/// of interaction, never a member name or a replacement context after an await.
@MainActor
final class MovieFeedbackStore: ObservableObject {
    @Published private(set) var state = MovieFeedbackState(context: nil, snapshot: nil, phase: .inactive)
    let disk: MovieFeedbackDisk
    private let movies: MovieStore
    private let users: UserStore
    private let profile = MovieSearchProfileGuard()
    private var generation = UUID()
    private var contentRevision = UUID()
    private var lease = MovieFeedbackLease()
    private var suspendedGroups = Set<String>()
    private var retryAction: MovieFeedbackOperation?
    private typealias Reply = Task<MovieFeedbackSnapshot?, Never>
    private var tail: (id: UUID, operation: MovieFeedbackOperation, reply: Reply)?

    init(movies: MovieStore, users: UserStore, disk: MovieFeedbackDisk) {
        self.movies = movies
        self.users = users
        self.disk = disk
        profile.observe(movies: movies, users: users) { [weak self] in self?.retire() }
        activate()
    }

    deinit {
        lease.invalidate()
    }

    var context: MovieFeedbackContext? {
        guard let current = state.context, lease.isValid,
              current == MovieFeedbackContext.capture(movies: movies, users: users,
                                                      generation: generation) else { return nil }
        return current
    }

    var entries: [MovieFeedbackEntry] {
        guard context != nil else { return [] }
        return state.snapshot?.entries ?? []
    }

    func visibility(for expected: MovieRatingWriteContext) -> MovieFeedbackVisibility {
        guard movies.ratingWriteContext == expected else { return .pending }
        guard let id = users.selectedUser?.id,
              users.users.lazy.filter({ $0.id == id }).prefix(2).count == 1 else { return .anonymous }
        guard let current = context, current.writeContext == expected else { return .pending }
        return MovieFeedbackVisibility(
            context: current, isReady: state.snapshot != nil,
            hiddenIDs: state.snapshot?.hiddenIDs ?? [], revision: contentRevision
        )
    }

    func load(context: MovieFeedbackContext) async {
        _ = await enqueue(.load, for: context)?.value
    }

    func retry(context: MovieFeedbackContext) async {
        guard let retryAction, state.error != nil else { return }
        _ = await enqueue(retryAction, for: context, retryRevision: state.revision)?.value
    }

    @discardableResult
    func hide(movieID: Int, title: String? = nil, year: Int? = nil,
              context: MovieFeedbackContext,
              accepting: (@MainActor () -> Bool)? = nil) async -> MovieFeedbackEntry? {
        let entry = MovieFeedbackEntry(movieID: movieID, changeID: UUID(), title: title, year: year)
        guard let snapshot = await enqueue(.hide(entry), for: context, accepting: accepting)?.value,
              self.context == context else { return nil }
        return snapshot.entries.first { $0.movieID == movieID }
    }

    @discardableResult
    func undo(_ entry: MovieFeedbackEntry, context: MovieFeedbackContext,
              accepting: (@MainActor () -> Bool)? = nil) async -> Bool {
        guard let snapshot = await enqueue(.undo(entry), for: context, accepting: accepting)?.value,
              self.context == context else { return false }
        return !snapshot.entries.contains { $0.movieID == entry.movieID }
    }

    func accessChanged(groupID: String, suspended: Bool = false) {
        guard let group = MovieFeedbackScope.canonical(groupID) else { return }
        if suspended { suspendedGroups.insert(group) }
        else { suspendedGroups.remove(group) }
        guard group == MovieFeedbackScope.canonical(movies.currentGroupId) else { return }
        retire()
    }

    // Store notifications arrive in willSet. Revoke even an already queued
    // transaction immediately, then capture the finished changes once.
    private func retire() {
        lease.invalidate()
        lease = MovieFeedbackLease()
        let next = UUID()
        generation = next
        tail = nil
        retryAction = nil
        state = MovieFeedbackState(context: nil, snapshot: nil, phase: .inactive)
        Task { @MainActor [weak self] in
            guard let self, self.generation == next else { return }
            self.activate()
        }
    }

    private func activate() {
        guard let current = MovieFeedbackContext.capture(movies: movies, users: users,
                                                         generation: generation) else { return }
        if let id = current.scope.groupID, suspendedGroups.contains(id) {
            state = MovieFeedbackState(context: nil, snapshot: nil, phase: .failed(.blocked))
            return
        }
        state = MovieFeedbackState(context: current, snapshot: nil, phase: .loading)
        _ = enqueue(.load, for: current)
    }

    // Chain publication as well as file operations. A completed older reply
    // must not replace the next window's newer snapshot on the main actor.
    private func enqueue(_ operation: MovieFeedbackOperation, for expected: MovieFeedbackContext,
                         retryRevision: UUID? = nil, accepting: (@MainActor () -> Bool)? = nil) -> Reply? {
        guard context == expected else { return nil }
        if operation == .load, let tail, tail.operation == .load { return tail.reply }
        let previous = tail?.reply
        let id = UUID()
        let reply = Reply { @MainActor [weak self] in
            _ = await previous?.value
            guard let self, self.context == expected else { return nil }
            defer { if self.tail?.id == id { self.tail = nil } }
            if let retryRevision, self.state.revision != retryRevision { return nil }
            // A card or its membership can change while another window writes.
            if let accepting, !accepting() { return nil }
            return await self.execute(operation, in: expected)
        }
        tail = (id, operation, reply)
        return reply
    }

    private func execute(_ operation: MovieFeedbackOperation,
                         in expected: MovieFeedbackContext) async -> MovieFeedbackSnapshot? {
        let previous = state.snapshot
        let permission = lease
        let phase: MovieFeedbackState.Phase = operation == .load ? .loading : .writing
        retryAction = nil
        if state.phase != phase {
            state = MovieFeedbackState(context: expected, snapshot: previous, phase: phase)
        }
        do {
            switch operation {
            case .load: break
            case .hide(let entry):
                guard entry.movieID > 0 else { throw MovieFeedbackError.invalidEntry }
            case .undo(let entry):
                guard previous?.entries.contains(where: {
                    $0.movieID == entry.movieID && $0.changeID == entry.changeID
                }) == true else { throw MovieFeedbackError.staleUndo }
            }
            let result = try await disk.perform(operation, scope: expected.scope, lease: permission)
            guard context == expected else { return nil }
            if previous != result { contentRevision = UUID() }
            state = MovieFeedbackState(context: expected, snapshot: result, phase: .ready)
            return result
        } catch {
            guard context == expected else { return nil }
            let issue = error as? MovieFeedbackError ?? .unavailable
            switch issue {
            case .invalidEntry, .staleUndo, .blocked, .retired: retryAction = .load
            default: retryAction = operation
            }
            let retained = issue == .blocked || issue == .retired ? nil : previous
            state = MovieFeedbackState(context: expected, snapshot: retained, phase: .failed(issue))
            return nil
        }
    }
}
