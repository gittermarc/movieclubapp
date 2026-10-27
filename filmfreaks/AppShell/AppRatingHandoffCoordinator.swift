import Foundation
import Combine
internal import SwiftUI

/// A navigation request never replaces a rating host until its existing close
/// contract succeeds and SwiftUI confirms that the host has disappeared.
@MainActor
final class AppRatingHandoffCoordinator: ObservableObject {
    private struct Registration {
        let id: UUID
        let close: @MainActor () async -> Bool
        let dismiss: @MainActor () -> Void
        var hasPresented: Bool
    }

    @Published private(set) var isTransitioning = false
    @Published private(set) var hasPendingRequest = false
    @Published private(set) var checkpointFailed = false
    @Published private(set) var activeSessionID: UUID?
    @Published private(set) var navigationRevision = UUID()
    private var registration: Registration?
    private var pendingOperation: (@MainActor () -> Void)?
    private var pendingCancellation: (@MainActor () -> Void)?
    private var pendingAdmission: (@MainActor () -> Bool)?
    private var awaitingDismissal = false
    private var disappearedWhileClosing = false

    @discardableResult
    func register(
        id: UUID,
        close: @escaping @MainActor () async -> Bool,
        dismiss: @escaping @MainActor () -> Void,
        isPresented: Bool = true
    ) -> Bool {
        guard registration == nil || registration?.id == id else { return false }
        if registration == nil { disappearedWhileClosing = false }
        registration = Registration(id: id, close: close, dismiss: dismiss, hasPresented: isPresented)
        activeSessionID = id
        return true
    }

    /// A reserved modal blocks competing navigation before SwiftUI mounts it.
    /// Existing rating registrations continue to start as presented.
    func presentationDidMount(id: UUID) {
        guard registration?.id == id else { return }
        registration?.hasPresented = true
    }

    /// Releasing a reservation for a modal that never mounted is distinct from
    /// reporting a real sheet end. Mounted presentations require didDismiss.
    func cancelUnpresented(id: UUID) {
        guard registration?.id == id, registration?.hasPresented == false else { return }
        finishRegistration(id: id)
    }

    /// At most one held navigation intent. A newer explicit action replaces it.
    func request(
        _ operation: @escaping @MainActor () -> Void,
        onCancel: (@MainActor () -> Void)? = nil,
        id: UUID = UUID(),
        admission: (@MainActor () -> Bool)? = nil
    ) {
        navigationRevision = id
        let superseded = pendingCancellation
        pendingCancellation = nil
        superseded?()
        pendingOperation = operation
        pendingCancellation = onCancel
        pendingAdmission = admission
        hasPendingRequest = true
        checkpointFailed = false
        beginHandoffIfNeeded()
    }

    func retry() {
        guard pendingOperation != nil else { return }
        checkpointFailed = false
        beginHandoffIfNeeded()
    }

    func cancelPending() {
        navigationRevision = UUID()
        clearPending()
    }

    private func clearPending() {
        let cancellation = pendingCancellation
        pendingOperation = nil
        pendingCancellation = nil
        pendingAdmission = nil
        hasPendingRequest = false
        checkpointFailed = false
        if disappearedWhileClosing && !isTransitioning {
            releaseRegistration()
        }
        cancellation?()
    }

    func didDismiss(id: UUID) {
        finishRegistration(id: id)
    }

    private func finishRegistration(id: UUID) {
        guard registration?.id == id else { return }
        if checkpointFailed && pendingOperation != nil {
            // A failed checkpoint never becomes successful merely because a
            // presentation disappeared. Retry still owns the original close closure.
            disappearedWhileClosing = true
            return
        }
        if isTransitioning && !awaitingDismissal {
            // Disappearance can race the asynchronous flush. Its result still gates navigation.
            disappearedWhileClosing = true
            return
        }
        releaseRegistration()
        isTransitioning = false
        runPendingOperation()
    }

    private func beginHandoffIfNeeded() {
        guard !isTransitioning, pendingOperation != nil else { return }
        guard let registration else {
            runPendingOperation()
            return
        }
        isTransitioning = true
        Task { @MainActor [weak self] in
            let saved = await registration.close()
            guard let self, self.registration?.id == registration.id else { return }
            guard saved else {
                self.isTransitioning = false
                self.checkpointFailed = self.pendingOperation != nil
                if self.pendingOperation == nil && self.disappearedWhileClosing {
                    self.releaseRegistration()
                }
                return
            }
            guard self.pendingOperation != nil else {
                self.isTransitioning = false
                if self.disappearedWhileClosing {
                    self.releaseRegistration()
                }
                return
            }
            // The checkpoint can suspend while the editor receives another
            // binding update. Validate the CURRENT intent after its last await.
            guard self.pendingAdmission?() != false else {
                self.isTransitioning = false
                self.clearPending()
                return
            }
            self.awaitingDismissal = true
            if self.disappearedWhileClosing {
                self.didDismiss(id: registration.id)
            } else {
                registration.dismiss()
            }
        }
    }

    private func runPendingOperation() {
        guard let operation = pendingOperation else { return }
        pendingOperation = nil
        pendingCancellation = nil
        pendingAdmission = nil
        hasPendingRequest = false
        checkpointFailed = false
        operation()
    }

    private func releaseRegistration() {
        registration = nil
        activeSessionID = nil
        awaitingDismissal = false
        disappearedWhileClosing = false
    }
}

private nonisolated struct AppRatingHandoffEnvironmentKey: EnvironmentKey {
    static let defaultValue: AppRatingHandoffCoordinator? = nil
}

extension EnvironmentValues {
    var appRatingHandoff: AppRatingHandoffCoordinator? {
        get { self[AppRatingHandoffEnvironmentKey.self] }
        set { self[AppRatingHandoffEnvironmentKey.self] = newValue }
    }
}
