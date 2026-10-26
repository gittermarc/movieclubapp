import Combine
import Foundation

/// A short-lived capability over the supplied stores. Capture before starting
/// an async action; neither a UUID group nor a local role grants cloud rights.
@MainActor
final class MovieNightPlanningAuthority {
    let context: MovieRatingWriteContext
    let actorID: UUID?
    let profileActivationID: UUID
    let storeRevision: UUID
    let permit = MovieNightCompletionPermit()
    var finalizationSource: MovieNightPollFinalizationLease?
    private let movies: MovieStore
    private let users: UserStore
    private weak var nights: MovieNightStore?
    private let ticket: GroupDiscoveryTicket?
    private let authorization: @MainActor (MovieRatingWriteContext) -> GroupDiscoveryTicket?
    private let verify: @MainActor (MovieRatingWriteContext) async throws -> Void
    private var observations: [AnyCancellable] = []
    private var pollDeliveryCheck: (@MainActor () -> Bool)?

    init(movies: MovieStore, users: UserStore, nights: MovieNightStore,
         authorization: @escaping @MainActor (MovieRatingWriteContext) -> GroupDiscoveryTicket?,
         verify: @escaping @MainActor (MovieRatingWriteContext) async throws -> Void) {
        self.movies = movies
        self.users = users
        self.nights = nights
        context = movies.ratingWriteContext
        actorID = users.selectedUser?.id
        profileActivationID = users.groupActivationID
        storeRevision = nights.activationRevision
        self.authorization = authorization
        self.verify = verify
        ticket = authorization(context)
        observations.append(movies.$currentGroupId.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.permit.invalidate() })
        observations.append(users.$selectedUser.map { $0?.id }.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.permit.invalidate() })
        observations.append(users.$users.map { $0.map(\.id).sorted { $0.uuidString < $1.uuidString } }
            .removeDuplicates().dropFirst().sink { [weak self] _ in self?.permit.invalidate() })
        // The existing account/routing authority is read on every boundary.
        // Store activation also invalidates all registered IO permits.
    }

    convenience init(movies: MovieStore, users: UserStore, nights: MovieNightStore, groups: CloudKitGroupStore) {
        self.init(movies: movies, users: users, nights: nights,
            authorization: { MovieNightCompletionLiveAccess.ticket(context: $0, groups: groups) },
            verify: { try await MovieNightCompletionLiveAccess.verify(context: $0, groups: groups) })
        observations.append(groups.$discovery.dropFirst().sink { [weak self] result in
            guard let self, result.ticket != self.ticket else { return }
            self.permit.invalidate()
        })
        let permit = self.permit
        for name in [Notification.Name.groupContextDidUpsert, .groupContextDidRemove] {
            observations.append(NotificationCenter.default.publisher(for: name).sink { _ in permit.invalidate() })
        }
    }

    var isCurrent: Bool {
        permit.isValid && contextIsCurrent && (pollDeliveryCheck?() ?? true)
    }

    var contextIsCurrent: Bool {
        movies.ratingWriteContext == context && users.currentGroupId == context.groupId
            && users.groupActivationID == profileActivationID && users.selectedUser?.id == actorID
            && actorID.map { id in users.users.contains { $0.id == id } } == true
            && nights?.activeContext == context && nights?.activationRevision == storeRevision
            && ticket != nil && authorization(context) == ticket
    }

    var currentMemberIDs: Set<UUID> { Set(users.users.map(\.id)) }

    var filmCandidates: MovieNightFilmPollCandidates? {
        guard let groupID = context.groupId, contextIsCurrent else { return nil }
        return MovieNightFilmPollCandidates(groupID: groupID,
            backlogMovies: movies.backlogMovies, watchedMovies: movies.movies)
    }

    func verifyAccess() async throws {
        guard isCurrent else { throw MovieNightPlanningError.invalidContext }
        do { try await verify(context) }
        catch let failure as GroupDiscoveryFailure where failure.kind == .permissionDenied {
            throw MovieNightPlanningError.permissionDenied
        } catch MovieNightPlanningError.permissionDenied {
            throw MovieNightPlanningError.permissionDenied
        } catch {
            // Unconfirmed admission is not a local storage failure and cannot
            // grant a fallback through a cached group.
            throw MovieNightPlanningError.invalidContext
        }
        guard isCurrent, !Task.isCancelled else { throw MovieNightPlanningError.invalidContext }
    }

    func bind(_ command: MovieNightPlanningCommand) throws -> MovieNightPlanningSourceLease {
        guard isCurrent, let nights else { throw MovieNightPlanningError.invalidContext }
        return try MovieNightPlanningSourceLease(command: command, movies: movies, nights: nights,
            permit: permit, accepted: nights.planningRecords.contains { $0.id == command.id })
    }

    func bindPoll(_ command: MovieNightPollCommand) throws -> MovieNightPollSourceLease {
        guard isCurrent, let nights else { throw MovieNightPollError.invalidContext }
        return try MovieNightPollSourceLease(command: command, nights: nights, movies: movies,
            permit: permit, accepted: nights.pollRecords.contains {
                $0.id == command.id && $0.groupID == command.groupID
            })
    }

    /// Recovery needs fresh event admission, while the original accepted
    /// candidate snapshot remains immutable even if its preset/backlog changed.
    func bindFilmPollDelivery(_ records: [MovieNightPollRecord]) throws {
        guard let nights else { throw MovieNightPollError.invalidContext }
        let filmRecords = records.filter { $0.command.filmEventID != nil }
        guard !filmRecords.isEmpty else { return }
        try nights.validateFilmPollDelivery(filmRecords)
        pollDeliveryCheck = { [weak nights] in
            guard let nights else { return false }
            return (try? nights.validateFilmPollDelivery(filmRecords)) != nil
        }
        observations.append(nights.$eventsByGroup.dropFirst().sink { [weak self] groups in
            guard let self else { return }
            for record in filmRecords {
                guard let eventID = record.command.filmEventID else { continue }
                let matches = (groups[record.groupID] ?? []).filter { $0.id == eventID }
                if matches.count != 1 || (try? MovieNightFilmPollEventEligibility.validate(
                    record.command.targetPoll, event: matches.first, actorID: record.actorID,
                    creating: false)) == nil {
                    self.permit.invalidate()
                    return
                }
            }
        })
    }

    func bindFinalization(_ plan: MovieNightPollFinalizationPlan) throws -> MovieNightPollFinalizationLease {
        guard isCurrent, let nights else { throw MovieNightPollError.invalidContext }
        let source = try MovieNightPollFinalizationLease(plan: plan, nights: nights, permit: permit, movies: movies)
        finalizationSource = source
        return source
    }
}
