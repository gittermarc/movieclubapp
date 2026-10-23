import Foundation
import Combine

/// Borrows the shell's existing stores and personal epoch. It owns only IDs and
/// presentation rights; raw drafts and submission stay with their existing owners.
@MainActor
final class MovieRatingContinuationModel: ObservableObject {
    @Published private(set) var run: MovieRatingContinuationRun?
    @Published var completionMessage: String?
    @Published private(set) var operationID: UUID?
    var ownedHandoffID: UUID?
    weak var movieStore: MovieStore?
    weak var userStore: UserStore?
    weak var handoff: AppRatingHandoffCoordinator?
    var contextProvider: (() -> ClubHomeContext?)?
    private var observations: Set<AnyCancellable> = []

    func bind(movieStore: MovieStore, userStore: UserStore, handoff: AppRatingHandoffCoordinator,
              navigation: AppShellState? = nil,
              contextProvider: @escaping () -> ClubHomeContext?) {
        guard self.movieStore !== movieStore || self.userStore !== userStore || self.handoff !== handoff else { return }
        stop()
        self.movieStore = movieStore
        self.userStore = userStore
        self.handoff = handoff
        self.contextProvider = contextProvider
        retire(on: movieStore.$currentGroupId.removeDuplicates())
        retire(on: userStore.$selectedUser.map { $0?.id }.removeDuplicates())
        retire(on: userStore.$users.removeDuplicates())
        handoff.$navigationRevision.dropFirst().sink { [weak self] revision in
            guard let self, revision != self.ownedHandoffID else { return }
            self.cancel()
        }.store(in: &observations)
        if let navigation {
            navigation.$pendingIntent.dropFirst().sink { [weak self] command in
                if command != nil { self?.cancel() }
            }.store(in: &observations)
        }
        // Re-render the counter from current memory, without I/O or a refresh.
        movieStore.$movies.dropFirst().sink { [weak self] _ in self?.objectWillChange.send() }.store(in: &observations)
        movieStore.$backlogMovies.dropFirst().sink { [weak self] _ in self?.objectWillChange.send() }.store(in: &observations)
    }

    func stop() {
        cancel()
        observations.removeAll()
        contextProvider = nil
        movieStore = nil
        userStore = nil
        handoff = nil
    }

    func cancel() {
        run = nil
        operationID = nil
        ownedHandoffID = nil
        completionMessage = nil
    }

    func isCurrent(_ selection: MovieRatingContinuationRun) -> Bool {
        guard run?.id == selection.id, let movies = movieStore, let users = userStore,
              selection.context == contextProvider?(), selection.context.hasPersonalContext,
              selection.context.writeContext == movies.ratingWriteContext,
              users.groupActivationID == selection.memberGroupActivationID,
              users.selectedUser?.id == selection.context.selectedUserID,
              movies.cacheLoadErrors[movies.groupKey(movies.currentGroupId)] == nil else { return false }
        return true
    }

    func pendingIDs(in selection: MovieRatingContinuationRun) -> [UUID] {
        guard isCurrent(selection), let movies = movieStore else { return [] }
        let available = Set(movies.movies.filter { isMissing($0, context: selection.context) }.map(\.id))
            .subtracting(Set(movies.backlogMovies.map(\.id)))
        return selection.remainingIDs.filter { available.contains($0) }
    }

    @discardableResult
    func start(context: ClubHomeContext, first request: MovieRatingFlowRequest? = nil) -> UUID? {
        guard operationID == nil, let movies = movieStore, let users = userStore,
              context == contextProvider?(), context.hasPersonalContext,
              context.writeContext == movies.ratingWriteContext,
              movies.cacheLoadErrors[movies.groupKey(movies.currentGroupId)] == nil else { return nil }
        if let request {
            guard request.writeContext == context.writeContext,
                  movies.ratingEligibility(for: request.movieId).canSubmitRating else { return nil }
        }
        let backlog = Set(movies.backlogMovies.map(\.id))
        let ids = movies.movies.filter {
            !backlog.contains($0.id) && isMissing($0, context: context) && $0.id != request?.movieId
        }.sorted(by: ClubHomeSnapshotBuilder.missingRatingOrder).map(\.id)
        guard request != nil || !ids.isEmpty else { return nil }
        let selection = MovieRatingContinuationRun(id: UUID(), context: context,
            memberGroupActivationID: users.groupActivationID, remainingIDs: ids,
            currentRequestID: request?.id, currentMovieID: request?.movieId)
        completionMessage = nil
        run = selection
        return selection.id
    }

    /// Called only at the final existing sheet-dismissal boundary. Skipped IDs
    /// leave the snapshot permanently; later additions can never join it.
    func takeNextRequest(runID: UUID) -> MovieRatingFlowRequest? {
        guard var selection = run, selection.id == runID else { return nil }
        guard isCurrent(selection) else { cancel(); return nil }
        selection.remainingIDs = pendingIDs(in: selection)
        guard let movieID = selection.remainingIDs.first else {
            let extra = movieStore?.movies.filter { isMissing($0, context: selection.context) }.count ?? 0
            completionMessage = extra == 0
                ? "Es sind keine weiteren eigenen Bewertungen offen. Dein Durchlauf ist abgeschlossen."
                : "Dein Durchlauf ist abgeschlossen. \(extra) weitere Bewertungen sind inzwischen offen; du kannst dafür einen neuen Durchlauf starten."
            run = nil
            operationID = nil
            ownedHandoffID = nil
            return nil
        }
        selection.remainingIDs.removeFirst()
        let request = MovieRatingFlowRequest(movieId: movieID, writeContext: selection.context.writeContext,
            entry: .ownRating, continuationID: selection.id)
        selection.currentMovieID = movieID
        selection.currentRequestID = request.id
        run = selection
        operationID = nil
        return request
    }

    func admits(_ request: MovieRatingFlowRequest) -> Bool {
        guard let selection = run, isCurrent(selection), request.continuationID == selection.id,
              request.id == selection.currentRequestID, request.movieId == selection.currentMovieID,
              let movie = movieStore?.movies.first(where: { $0.id == request.movieId }),
              movieStore?.ratingEligibility(for: request.movieId).canSubmitRating == true else { return false }
        return isMissing(movie, context: selection.context)
    }

    func presentation(for request: MovieRatingFlowRequest) -> MovieRatingContinuationPresentation? {
        guard let movies = movieStore, let context = contextProvider?(), context.hasPersonalContext,
              context.writeContext == request.writeContext,
              movies.ratingEligibility(for: request.movieId).canSubmitRating else { return nil }
        if let selection = run, selection.currentRequestID == request.id, isCurrent(selection) {
            return .init(remainingCount: pendingIDs(in: selection).count, isRunning: true, isBusy: operationID != nil)
        }
        guard operationID == nil else { return nil }
        let backlog = Set(movies.backlogMovies.map(\.id))
        let count = movies.movies.filter {
            $0.id != request.movieId && !backlog.contains($0.id) && isMissing($0, context: context)
        }.count
        return .init(remainingCount: count, isRunning: false, isBusy: false)
    }

    func beginOperation() -> UUID? {
        guard operationID == nil else { return nil }
        let id = UUID()
        operationID = id
        return id
    }

    func endOperation(_ id: UUID) {
        guard operationID == id else { return }
        operationID = nil
    }

    func hostDidDisappear(_ request: MovieRatingFlowRequest) {
        guard run?.currentRequestID == request.id else { return }
        // An owned handoff still needs the real sheet onDismiss before opening.
        if ownedHandoffID == nil { cancel() }
    }

    func hostDidAppear(_ request: MovieRatingFlowRequest) {
        guard run?.currentRequestID == request.id else { return }
        ownedHandoffID = nil
    }

    private func isMissing(_ movie: Movie, context: ClubHomeContext) -> Bool {
        let groupID = RatingDraftKey.canonicalGroupId(movie.groupId)
        return (groupID == nil || groupID == RatingDraftKey.canonicalGroupId(context.writeContext.groupId))
            && context.personalRatingContext.status(in: movie) == .missing
    }

    private func retire<P: Publisher>(on publisher: P) where P.Failure == Never {
        publisher.dropFirst().sink { [weak self] _ in self?.cancel() }.store(in: &observations)
    }
}
