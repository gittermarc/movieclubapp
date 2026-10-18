import Foundation

/// Coordinates context-changing work over the existing rating hosts in every
/// window. It owns no session/editor; registrations are weak and local to an inbox.
@MainActor
final class AppWindowRatingHandoffs {
    private final class Window {
        weak var coordinator: AppRatingHandoffCoordinator?
        init(_ coordinator: AppRatingHandoffCoordinator) { self.coordinator = coordinator }
    }

    private struct Participant: Hashable {
        let windowID: UUID
        let sessionID: UUID
    }

    private final class Transition {
        let id: UUID
        let operation: @MainActor () -> Void
        let onCancel: (@MainActor () -> Void)?
        var pending: [Participant: AppRatingHandoffCoordinator] = [:]

        init(id: UUID, operation: @escaping @MainActor () -> Void, onCancel: (@MainActor () -> Void)?) {
            self.id = id
            self.operation = operation
            self.onCancel = onCancel
        }
    }

    private var windows: [UUID: Window] = [:]
    private var transition: Transition?

    func register(windowID: UUID, coordinator: AppRatingHandoffCoordinator) {
        windows[windowID] = Window(coordinator)
    }

    func unregister(windowID: UUID) {
        windows.removeValue(forKey: windowID)
        if let transition, transition.pending.keys.contains(where: { $0.windowID == windowID }) {
            cancel(transitionID: transition.id)
        }
    }

    func request(
        _ operation: @escaping @MainActor () -> Void,
        onCancel: (@MainActor () -> Void)? = nil,
        id: UUID = UUID()
    ) {
        if let transition { cancel(transitionID: transition.id) }
        let next = Transition(id: id, operation: operation, onCancel: onCancel)
        transition = next
        advance(transitionID: next.id)
    }

    func cancel(id: UUID) { cancel(transitionID: id) }

    private func advance(transitionID: UUID) {
        guard let transition, transition.id == transitionID else { return }
        windows = windows.filter { $0.value.coordinator != nil }
        var joining: [(Participant, AppRatingHandoffCoordinator)] = []
        for (windowID, window) in windows {
            guard let coordinator = window.coordinator,
                  let sessionID = coordinator.activeSessionID else { continue }
            let participant = Participant(windowID: windowID, sessionID: sessionID)
            guard transition.pending[participant] == nil else { continue }
            transition.pending[participant] = coordinator
            joining.append((participant, coordinator))
        }
        guard !transition.pending.isEmpty else {
            self.transition = nil
            transition.operation()
            return
        }
        for (participant, coordinator) in joining {
            guard self.transition?.id == transitionID else { return }
            coordinator.request({ [weak self] in
                guard let self, let active = self.transition, active.id == transitionID else { return }
                active.pending.removeValue(forKey: participant)
                // New hosts can appear while another window flushes. Before
                // committing shared context, inspect the current active IDs again.
                self.advance(transitionID: transitionID)
            }, onCancel: { [weak self] in
                self?.cancel(transitionID: transitionID)
            })
        }
    }

    private func cancel(transitionID: UUID) {
        guard let transition, transition.id == transitionID else { return }
        self.transition = nil
        // Remove ownership first: each coordinator's cancellation callback is
        // allowed to re-enter this registry and must remain idempotent.
        for coordinator in transition.pending.values { coordinator.cancelPending() }
        transition.onCancel?()
    }
}
