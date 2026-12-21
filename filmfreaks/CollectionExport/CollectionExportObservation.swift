import Combine
import Foundation

/// All events are synchronous on the stores' actor. The receiver only retires
/// the old generation here. No lists, member or group are captured in willSet.
@MainActor
final class CollectionExportObservation {
    private var subscriptions = Set<AnyCancellable>()

    init(
        movies: MovieStore, users: UserStore, groups: CloudKitGroupStore?, groupID: String?,
        invalidate: @escaping @MainActor () -> Void,
        discovery: @escaping @MainActor (GroupDiscoveryTicket?) -> Void,
        rename: @escaping @MainActor () -> Void
    ) {
        @MainActor func watch<Value>(_ publisher: Published<Value>.Publisher) {
            publisher.dropFirst().sink { _ in invalidate() }.store(in: &subscriptions)
        }
        watch(movies.$movies)
        watch(movies.$backlogMovies)
        watch(movies.$currentGroupId)
        watch(movies.$ratingGroupActivationID)
        watch(movies.$isRepairingMovieCache)
        watch(users.$users)
        watch(users.$groupActivationID)
        users.$selectedUser.removeDuplicates().dropFirst()
            .sink { _ in invalidate() }.store(in: &subscriptions)
        movies.localReadInterrupted.merge(with: users.memberReadContextChanged)
            .sink { _ in invalidate() }.store(in: &subscriptions)
        movies.$currentGroupName.removeDuplicates().dropFirst()
            .sink { _ in rename() }.store(in: &subscriptions)

        guard let groupID, let groups else { return }
        groups.$discovery.dropFirst().sink { [weak groups] incoming in
            guard let groups else { return invalidate() }
            switch CollectionExportAccess.check(groupID: groupID, groups: groups, result: incoming) {
            case .failure: invalidate()
            case .success(let ticket): discovery(ticket)
            }
        }.store(in: &subscriptions)
    }
}
