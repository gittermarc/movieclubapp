import Combine
import Foundation

/// Event-driven registration for inline branch changes. SwiftUI may mount the
/// next editor before removing its predecessor; it must wait for that owner's
/// real dismissal rather than replace an active rating or poll close session.
@MainActor
final class MovieNightPollHandoffRegistration: ObservableObject {
    @Published private(set) var isRegistered = false
    private weak var coordinator: AppRatingHandoffCoordinator?
    private var id: UUID?
    private var isMounted = false
    private var generation = UUID()
    private var observation: AnyCancellable?
    private var close: (@MainActor () async -> Bool)?
    private var dismiss: (@MainActor () -> Void)?
    private let schedule: @MainActor (@escaping @MainActor () -> Void) -> Void

    init(schedule: @escaping @MainActor (@escaping @MainActor () -> Void) -> Void = { action in
        Task { @MainActor in action() }
    }) {
        self.schedule = schedule
    }

    func activate(id: UUID, coordinator: AppRatingHandoffCoordinator,
                  close: @escaping @MainActor () async -> Bool,
                  dismiss: @escaping @MainActor () -> Void) {
        guard !isMounted || self.id != id || self.coordinator !== coordinator else { return }
        deactivate()
        isMounted = true
        self.id = id
        self.coordinator = coordinator
        self.close = close
        self.dismiss = dismiss
        let requestedGeneration = generation
        observation = coordinator.$activeSessionID.dropFirst().sink { [weak self] _ in
            // Published emits before assignment. One actor hop reads the final
            // owner and is bounded to this mounted generation; there is no poller.
            self?.schedule { [weak self] in self?.register(generation: requestedGeneration) }
        }
        register(generation: requestedGeneration)
    }

    func deactivate() {
        isMounted = false
        generation = UUID()
        observation = nil
        let wasRegistered = isRegistered
        isRegistered = false
        let previousID = id
        let previousCoordinator = coordinator
        id = nil
        coordinator = nil
        close = nil
        dismiss = nil
        if wasRegistered, let previousID { previousCoordinator?.didDismiss(id: previousID) }
    }

    private func register(generation requestedGeneration: UUID) {
        guard isMounted, generation == requestedGeneration, !isRegistered,
              let coordinator, let id, let close, let dismiss else { return }
        isRegistered = coordinator.register(id: id, close: close, dismiss: dismiss)
    }
}
