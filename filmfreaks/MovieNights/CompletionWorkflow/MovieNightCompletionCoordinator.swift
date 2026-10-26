import Combine
import Foundation

/// Owned once by FilmfreaksLiveAppEnvironment. All windows submit to this same
/// service over the existing stores, handoff registry and transport queues.
@MainActor
final class MovieNightCompletionCoordinator: ObservableObject {
    struct Running {
        let id: UUID
        let request: MovieNightCompletionWorkflowRequest
        let task: Task<MovieNightCompletionOutcome, Never>
    }

    let movies: MovieStore
    let users: UserStore
    let nights: MovieNightStore
    let journal: MovieNightCompletionWorkflowJournal
    let handoffs: AppWindowRatingHandoffs
    let authorization: @MainActor (MovieRatingWriteContext) -> GroupDiscoveryTicket?
    let verifyWriteAccess: @MainActor (MovieRatingWriteContext) async throws -> Void
    let now: @MainActor () -> Date
    /// A controlled local seam for fault/restart tests; live performs no work.
    let didReach: @MainActor (MovieNightCompletionOutcome.Boundary) async throws -> Void
    @Published var running: [String: Running] = [:]
    @Published private(set) var outcomes: [String: MovieNightCompletionOutcome] = [:]
    @Published private(set) var journalIssue: String?

    init(movieStore: MovieStore, userStore: UserStore, movieNightStore: MovieNightStore,
         journal: MovieNightCompletionWorkflowJournal, handoffs: AppWindowRatingHandoffs,
         authorization: @escaping @MainActor (MovieRatingWriteContext) -> GroupDiscoveryTicket?,
         verifyWriteAccess: @escaping @MainActor (MovieRatingWriteContext) async throws -> Void,
         now: @escaping @MainActor () -> Date = { Date() },
         didReach: @escaping @MainActor (MovieNightCompletionOutcome.Boundary) async throws -> Void = { _ in }) {
        movies = movieStore
        users = userStore
        nights = movieNightStore
        self.journal = journal
        self.handoffs = handoffs
        self.authorization = authorization
        self.verifyWriteAccess = verifyWriteAccess
        self.now = now
        self.didReach = didReach
        nights.planningIsBlocked = { [weak self] group, event in
            guard let self else { return true }
            let key = MovieNightCompletion.storageKey(eventID: event, groupID: group)
            if self.running[key] != nil { return true }
            guard let intent = try self.journal.entries()[key] else { return false }
            return intent.stage != .finished
        }
        nights.filmFinalizationIsBlocked = nights.planningIsBlocked
    }

    func complete(_ request: MovieNightCompletionWorkflowRequest) async -> MovieNightCompletionOutcome {
        guard isCurrent(request), !Task.isCancelled else { return invalid(request) }
        let eventKey = MovieNightEventQueueKey(groupId: request.intent.completion.groupID,
            eventId: request.intent.completion.eventID)
        guard !nights.planningBusy.contains(eventKey),
              !nights.filmPollWrites.values.contains(eventKey) else {
            return outcome(.conflict, request.intent, message: MovieNightPlanningError.conflict.localizedDescription)
        }
        let key = request.intent.key
        // Read-only repetition after acceptance is allowed from another window,
        // even though its old source lease retired when the first window moved
        // the film. It cannot authorize another film mutation or another event.
        do {
            if let saved = try journal.entries()[key], saved.stage == .finished,
               sameSelection(saved, request.intent),
               nights.events(for: saved.completion.groupID).first(where: { $0.id == saved.completion.eventID })?.completion == saved.completion {
                return await repeatFinished(saved, request: request)
            }
        } catch {
            return outcome(.recoverableFailure, request.intent, boundary: .intent, message: error.localizedDescription)
        }
        if let existing = running[key] {
            guard sameSelection(existing.request.intent, request.intent) else {
                return outcome(.conflict, request.intent, message: MovieNightCompletionWorkflowError.eventChanged.localizedDescription)
            }
            let result = await existing.task.value
            return isCurrent(request) && !Task.isCancelled ? result : invalid(request)
        }
        let id = UUID()
        let task = Task { @MainActor in await self.run(request) }
        running[key] = Running(id: id, request: request, task: task)
        let permit = request.eventRequest.permit
        let result = await withTaskCancellationHandler(operation: { await task.value },
            onCancel: { permit.invalidate(); task.cancel() })
        if running[key]?.id == id { running.removeValue(forKey: key) }
        guard isCurrent(request), !Task.isCancelled else { return invalid(request) }
        outcomes[key] = result
        return result
    }

    func isCurrent(_ request: MovieNightCompletionWorkflowRequest) -> Bool {
        movies.ratingWriteContext == request.eventRequest.context
            && nights.activeContext == request.eventRequest.context
            && users.currentGroupId == request.eventRequest.context.groupId
            && users.selectedUser?.id == request.intent.completion.actorUserID
            && request.session.isContextCurrent(request.eventRequest)
            && authorization(request.eventRequest.context) == request.authorization
    }

    func outcome(_ status: MovieNightCompletionOutcome.Status, _ intent: MovieNightCompletionIntent,
                 boundary: MovieNightCompletionOutcome.Boundary? = nil, message: String) -> MovieNightCompletionOutcome {
        .init(status: status, operationID: intent.id, movieID: intent.moviePlan.movieID,
              boundary: boundary, message: message)
    }

    func invalid(_ request: MovieNightCompletionWorkflowRequest) -> MovieNightCompletionOutcome {
        outcome(.invalidAction, request.intent, message: MovieNightCompletionWorkflowError.unavailable.localizedDescription)
    }

    func sameSelection(_ a: MovieNightCompletionIntent, _ b: MovieNightCompletionIntent) -> Bool {
        a.completion.eventID == b.completion.eventID && a.completion.groupID == b.completion.groupID
            && a.completion.actorUserID == b.completion.actorUserID
            && a.moviePlan.movieID == b.moviePlan.movieID
            && a.completion.watchedDate == b.completion.watchedDate && a.completion.location == b.completion.location
    }

    func publish(_ value: MovieNightCompletionOutcome, for intent: MovieNightCompletionIntent) {
        outcomes[intent.key] = value
    }

    func reportJournalIssue(_ error: Error) { journalIssue = error.localizedDescription }
    func clearJournalIssue() { journalIssue = nil }

    private func repeatFinished(_ intent: MovieNightCompletionIntent,
                                request: MovieNightCompletionWorkflowRequest) async -> MovieNightCompletionOutcome {
        do {
            let snapshot = try await nights.persistence.loadConfirmed()
            guard isCurrent(request), !Task.isCancelled else { return invalid(request) }
            guard snapshot.eventsByGroup[intent.completion.groupID]?.first(where: { $0.id == intent.completion.eventID })?.completion == intent.completion else {
                throw MovieNightCompletionWorkflowError.eventChanged
            }
            nights.restoreCompletionSeeds(snapshot)
            let result = try finishedOutcome(intent, eventPending: snapshot.pendingCompletionIDs[intent.key] == intent.id)
            outcomes[intent.key] = result
            return result
        } catch {
            guard isCurrent(request), !Task.isCancelled else { return invalid(request) }
            return failure(error, request: request, accepted: intent, boundary: .finish)
        }
    }
}
