import Combine
import Foundation

/// A local observer, with no persistence or service work. Retires old callbacks
/// synchronously in willSet, including profile A -> B -> A before a view update.
@MainActor
final class MovieSearchProfileGuard {
    private(set) var activationID = UUID()
    private weak var movies: MovieStore?
    private weak var users: UserStore?
    private var observations = Set<AnyCancellable>()
    private var onChange: (@MainActor () -> Void)?

    /// Keep the selected UUID distinct from its current membership. Removal
    /// and re-insertion can both happen without a selectedUser publication.
    nonisolated private struct Selection: Equatable {
        let id: UUID?
        let isUnique: Bool

        init(id: UUID?, members: [User]) {
            self.id = id
            isUnique = id.map { selected in
                members.lazy.filter { $0.id == selected }.prefix(2).count == 1
            } ?? false
        }
    }

    private var selection: Selection?

    /// The window can outlive a sheet's collection. Observe the actual stores
    /// directly and retain the same activation across presentations.
    func bind(to other: MovieSearchProfileGuard, onChange: @escaping @MainActor () -> Void) -> Bool {
        guard let sourceMovies = other.movies, let sourceUsers = other.users else {
            guard !observations.isEmpty else { return false }
            reset()
            return true
        }
        guard movies !== sourceMovies || users !== sourceUsers else {
            self.onChange = onChange
            return false
        }
        observe(movies: sourceMovies, users: sourceUsers, onChange: onChange)
        return true
    }

    func observe(movies: MovieStore, users: UserStore, onChange: @escaping @MainActor () -> Void) {
        reset()
        self.movies = movies
        self.users = users
        self.onChange = onChange
        users.$selectedUser.map { $0?.id }.removeDuplicates()
            .combineLatest(users.$users)
            .map { pair in Selection(id: pair.0, members: pair.1) }
            .removeDuplicates()
            .sink { [weak self] next in
                guard let self else { return }
                let initial = self.selection == nil
                self.selection = next
                if !initial { self.retire() }
            }
            .store(in: &observations)
        watch(movies.$currentGroupId)
        watch(movies.$ratingGroupActivationID)
        watch(users.$groupActivationID)
    }

    func memberID(for context: MovieRatingWriteContext) -> UUID? {
        guard let movies, let users, let selection, selection.isUnique,
              let id = selection.id, users.selectedUser?.id == id,
              MovieTasteSource.capture(movies: movies, users: users, expected: context,
                                       memberActivationID: users.groupActivationID) != nil else { return nil }
        return id
    }

    private func watch<Value: Equatable>(_ publisher: Published<Value>.Publisher) {
        publisher.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.retire() }
            .store(in: &observations)
    }

    private func retire() {
        activationID = UUID()
        onChange?()
    }

    private func reset() {
        observations.removeAll()
        movies = nil
        users = nil
        selection = nil
        onChange = nil
        activationID = UUID()
    }
}
