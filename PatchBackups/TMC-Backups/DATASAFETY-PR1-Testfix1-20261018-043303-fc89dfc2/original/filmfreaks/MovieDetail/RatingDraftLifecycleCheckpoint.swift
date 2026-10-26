import Foundation
internal import UIKit

/// Explicit navigation/scene checkpoints outlive the originating SwiftUI view.
/// A short background lease also lets the serialized writer finish on suspension.
@MainActor
enum RatingDraftLifecycleCheckpoint {
    static func schedule(_ editor: RatingDraftEditor) {
        // Acquire the lease in the scene/navigation callback before yielding.
        let lease = RatingDraftBackgroundLease()
        Task {
            await editor.flush()
            lease.end()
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
private final class RatingDraftBackgroundLease {
    private var identifier: UIBackgroundTaskIdentifier = .invalid

    init() {
        identifier = UIApplication.shared.beginBackgroundTask(withName: "Bewertungsentwurf sichern") { [weak self] in
            Task { @MainActor [weak self] in self?.end() }
        }
    }

    func end() {
        guard identifier != .invalid else { return }
        UIApplication.shared.endBackgroundTask(identifier)
        identifier = .invalid
    }
}
