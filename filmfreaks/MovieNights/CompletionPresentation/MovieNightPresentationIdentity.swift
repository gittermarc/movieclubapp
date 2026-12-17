import Combine
import Foundation

/// Presentation rights over supplied stores. A selection round trip retires this
/// instance synchronously, before SwiftUI can redraw or start an action task.
@MainActor
final class MovieNightPresentationIdentity: ObservableObject {
    let context: MovieRatingWriteContext
    let session: MovieNightCompletionSession
    private let openingMemberID: UUID?
    private let matchesStores: @MainActor () -> Bool
    private let sameActivationWithoutProfile: @MainActor () -> Bool
    private var retiredByDeselection = false
    @Published private(set) var isRetired = false
    private var observations: [AnyCancellable] = []

    init(movies: MovieStore, users: UserStore, nights: MovieNightStore) {
        let context = movies.ratingWriteContext
        self.context = context
        openingMemberID = users.selectedUser?.id
        session = MovieNightCompletionSession(movieStore: movies, userStore: users, movieNightStore: nights)
        let userActivation = users.groupActivationID
        let nightActivation = nights.activationRevision
        sameActivationWithoutProfile = { [weak users, weak nights] in
            guard let users, let nights else { return false }
            return users.selectedUser == nil && users.groupActivationID == userActivation
                && nights.activationRevision == nightActivation
        }
        matchesStores = { [weak movies, weak users, weak nights] in
            guard let movies, let users, let nights,
                  movies.ratingWriteContext == context, users.currentGroupId == context.groupId,
                  nights.activeContext == context else { return false }
            return users.selectedUser == nil || users.users.contains { $0.id == users.selectedUser?.id }
        }
        observations.append(movies.$currentGroupId.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.retire() })
        observations.append(users.$selectedUser.map { $0?.id }.removeDuplicates().dropFirst()
            .sink { [weak self] next in
                guard let self else { return }
                let deselected = next == nil && !self.isRetired && self.matchesStores()
                self.retire()
                self.retiredByDeselection = deselected
            })
        observations.append(users.$users.map { $0.map(\.id).sorted { $0.uuidString < $1.uuidString } }
            .removeDuplicates().dropFirst().sink { [weak self] _ in self?.retire() })
    }

    var isCurrent: Bool { !isRetired && session.contextRemainsCurrent && matchesStores() }

    /// An accepted intent blocks planning but its owner may reopen that exact
    /// completion. The coordinator still validates all writes and retries.
    func canOpenCompletionForm(eventID: UUID, pending: MovieNightCompletionIntent?) -> Bool {
        guard isCurrent else { return false }
        guard let pending else { return true }
        let saved = pending.completion
        return pending.stage != .finished && saved.groupID == context.groupId
            && saved.eventID == eventID && saved.actorUserID == openingMemberID
    }

    /// Only a new rating route may present member selection after deselection.
    /// The original session, forms and previously issued routes stay retired.
    var canStartNewRatingRoute: Bool {
        isCurrent || (retiredByDeselection && sameActivationWithoutProfile() && matchesStores())
    }

    func retire() {
        retiredByDeselection = false
        session.invalidate()
        isRetired = true
    }
}
