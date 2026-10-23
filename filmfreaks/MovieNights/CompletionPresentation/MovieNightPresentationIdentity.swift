import Combine
import Foundation

/// Presentation rights over supplied stores. A selection round trip retires this
/// instance synchronously, before SwiftUI can redraw or start an action task.
@MainActor
final class MovieNightPresentationIdentity: ObservableObject {
    let context: MovieRatingWriteContext
    let session: MovieNightCompletionSession
    private let matchesStores: @MainActor () -> Bool
    @Published private(set) var isRetired = false
    private var observations: [AnyCancellable] = []

    init(movies: MovieStore, users: UserStore, nights: MovieNightStore) {
        let context = movies.ratingWriteContext
        self.context = context
        session = MovieNightCompletionSession(movieStore: movies, userStore: users, movieNightStore: nights)
        matchesStores = { [weak movies, weak users, weak nights] in
            guard let movies, let users, let nights,
                  movies.ratingWriteContext == context, users.currentGroupId == context.groupId,
                  nights.activeContext == context else { return false }
            return users.selectedUser == nil || users.users.contains { $0.id == users.selectedUser?.id }
        }
        observations.append(movies.$currentGroupId.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.retire() })
        observations.append(users.$selectedUser.map { $0?.id }.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.retire() })
        observations.append(users.$users.map { $0.map(\.id).sorted { $0.uuidString < $1.uuidString } }
            .removeDuplicates().dropFirst().sink { [weak self] _ in self?.retire() })
    }

    var isCurrent: Bool { !isRetired && session.contextRemainsCurrent && matchesStores() }

    func retire() {
        session.invalidate()
        isRetired = true
    }
}
