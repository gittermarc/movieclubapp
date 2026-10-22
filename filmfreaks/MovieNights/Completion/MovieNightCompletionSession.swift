import Combine
import Foundation

/// Internal groundwork for PR 4/5, with no public action or automatic completion.
/// Owns only request rights and observes the supplied, already existing stores.
@MainActor
final class MovieNightCompletionSession {
    private let movies: MovieStore
    private let users: UserStore
    private let nights: MovieNightStore
    private let originalContext: MovieRatingWriteContext
    private let originalUserActivationID: UUID
    private let originalNightActivationRevision: UUID
    private let profileActivationID = UUID()
    private var retired = false
    private var requests: [UUID: MovieNightCompletionRequest] = [:]
    private var observations: [AnyCancellable] = []

    init(movieStore: MovieStore, userStore: UserStore, movieNightStore: MovieNightStore) {
        movies = movieStore
        users = userStore
        nights = movieNightStore
        originalContext = movieStore.ratingWriteContext
        originalUserActivationID = userStore.groupActivationID
        originalNightActivationRevision = movieNightStore.activationRevision
        observations.append(movieStore.$currentGroupId.removeDuplicates().dropFirst().sink { [weak self] _ in self?.invalidate() })
        observations.append(userStore.$selectedUser.map { $0?.id }.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.invalidate() })
        observations.append(userStore.$users.map { $0.map(\.id).sorted { $0.uuidString < $1.uuidString } }
            .removeDuplicates().dropFirst().sink { [weak self] _ in self?.invalidate() })
        observations.append(movieNightStore.$eventsByGroup.dropFirst().sink { [weak self] groups in
            guard let self else { return }
            for request in self.requests.values {
                let event = groups[request.expectedEvent.groupId]?.first { $0.id == request.expectedEvent.id }
                if event != request.expectedEvent && event?.completion != request.completion {
                    request.permit.invalidate()
                }
            }
        })
    }

    func prepare(eventID: UUID, completionID: UUID = UUID(), completedAt: Date,
                 watchedDate: Date, actualMovie: MovieNightMovieRef? = nil,
                 location: String? = nil) throws -> MovieNightCompletionRequest {
        guard contextRemainsCurrent, originalContext == movies.ratingWriteContext,
              users.groupActivationID == originalUserActivationID,
              nights.activeContext == originalContext,
              let group = originalContext.groupId, users.currentGroupId == group,
              let actor = users.selectedUser?.id, users.users.contains(where: { $0.id == actor }),
              let event = nights.events(for: group).first(where: { $0.id == eventID }) else {
            throw MovieNightCompletionError.superseded
        }
        let completion = MovieNightCompletion(completionID: completionID, eventID: eventID, groupID: group,
            completedAt: completedAt, actorUserID: actor, watchedDate: watchedDate,
            actualMovie: actualMovie, location: location)
        if let payload = event.completionPayload {
            guard try payload.value(eventID: eventID, groupID: group) == completion else {
                throw MovieNightCompletionError.conflict
            }
        }
        let request = MovieNightCompletionRequest(requestID: UUID(), context: originalContext,
            profileActivationID: profileActivationID, storeRevision: nights.activationRevision,
            expectedEvent: event, completion: completion, permit: MovieNightCompletionPermit())
        requests[request.requestID] = request
        return request
    }

    func commit(_ request: MovieNightCompletionRequest) async throws -> MovieNightCompletionReceipt {
        try await nights.commitCompletion(request, isCurrent: { [weak self] in self?.isCurrent(request) == true })
    }

    func invalidate() {
        retired = true
        for request in requests.values { request.permit.invalidate() }
    }

    func isCurrent(_ request: MovieNightCompletionRequest) -> Bool {
        // Preserve PR 3's conflict precedence: a competing current completion
        // is reported by the target validator before an invalid IO permit.
        isContextCurrent(request)
    }

    var contextRemainsCurrent: Bool {
        !retired && originalContext == movies.ratingWriteContext
            && users.groupActivationID == originalUserActivationID
            && nights.activeContext == originalContext
            && nights.activationRevision == originalNightActivationRevision
    }

    func isContextCurrent(_ request: MovieNightCompletionRequest) -> Bool {
        guard contextRemainsCurrent, let registered = requests[request.requestID], registered.permit === request.permit,
              registered.context == request.context, registered.profileActivationID == request.profileActivationID,
              registered.storeRevision == request.storeRevision, registered.expectedEvent == request.expectedEvent,
              registered.completion == request.completion,
              request.context == originalContext, movies.ratingWriteContext == originalContext,
              request.profileActivationID == profileActivationID,
              nights.activeContext == originalContext, nights.activationRevision == request.storeRevision,
              users.currentGroupId == request.context.groupId,
              users.groupActivationID == originalUserActivationID,
              users.selectedUser?.id == request.completion.actorUserID,
              users.users.contains(where: { $0.id == request.completion.actorUserID })
        else { return false }
        return true
    }
}
