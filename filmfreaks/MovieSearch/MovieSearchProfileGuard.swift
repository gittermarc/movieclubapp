import Combine
import Foundation

/// A local observer, with no persistence or service work. Retires old callbacks
/// synchronously in willSet, including profile A -> B -> A before a view update.
@MainActor
final class MovieSearchProfileGuard {
    private(set) var activationID = UUID()
    private var observation: AnyCancellable?

    func observe(_ userStore: UserStore, onChange: @escaping @MainActor () -> Void) {
        observation = userStore.$selectedUser.map { $0?.id }.removeDuplicates().dropFirst()
            .sink { [weak self] _ in
                self?.activationID = UUID()
                Task { @MainActor in onChange() }
            }
    }
}
