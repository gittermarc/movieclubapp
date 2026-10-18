import Foundation
internal import UIKit

/// Explicit navigation/scene checkpoints outlive the originating SwiftUI view.
/// Live app checkpoints acquire short background time for suspension; isolated
/// test/preview checkpoints retain the same writer without UIApplication leases.
@MainActor
enum RatingDraftLifecycleCheckpoint {
    @discardableResult
    static func schedule(_ editor: RatingDraftEditor) -> Task<Void, Never> {
        // Acquire the lease in the scene/navigation callback before yielding.
        let lease = RatingDraftBackgroundLease()
        return Task {
            defer { lease.end() }
            _ = await editor.flush()
        }
    }

    @discardableResult
    static func flush(_ editor: RatingDraftEditor) async -> Bool {
        let lease = RatingDraftBackgroundLease()
        defer { lease.end() }
        return await editor.flush()
    }
}

@MainActor
protocol RatingDraftBackgroundTaskManaging {
    func begin(expiration: @escaping @MainActor @Sendable () -> Void) -> UIBackgroundTaskIdentifier
    func end(_ identifier: UIBackgroundTaskIdentifier)
}

@MainActor
private final class UIKitRatingDraftBackgroundTasks: RatingDraftBackgroundTaskManaging {
    func begin(expiration: @escaping @MainActor @Sendable () -> Void) -> UIBackgroundTaskIdentifier {
        UIApplication.shared.beginBackgroundTask(withName: "Bewertungsentwurf sichern") {
            Task { @MainActor in expiration() }
        }
    }

    func end(_ identifier: UIBackgroundTaskIdentifier) {
        UIApplication.shared.endBackgroundTask(identifier)
    }
}

@MainActor
final class RatingDraftBackgroundLease {
    private var identifier: UIBackgroundTaskIdentifier = .invalid
    private var backend: (any RatingDraftBackgroundTaskManaging)?
    private var hasExpired = false

    init(
        allowsBackgroundTasks: Bool = DataSafetyRuntime.allowsLiveServices,
        backend: (any RatingDraftBackgroundTaskManaging)? = nil
    ) {
        // Hosted unit tests, explicit UI fixtures and previews still checkpoint
        // drafts, but must never acquire a real UIApplication background task.
        guard allowsBackgroundTasks else { return }
        let backend = backend ?? UIKitRatingDraftBackgroundTasks()
        self.backend = backend
        identifier = backend.begin { [weak self] in
            self?.hasExpired = true
            self?.end()
        }
        // Also tolerate an implementation expiring during begin().
        if hasExpired { end() }
    }

    func end() {
        guard identifier != .invalid else { return }
        let completed = identifier
        identifier = .invalid
        backend?.end(completed)
    }
}
