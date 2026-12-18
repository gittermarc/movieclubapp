import Foundation
internal import UIKit

/// Mirror data protection events without calling UIApplication from the file queue.
/// The lock covers only the flag, never a disk operation.
nonisolated final class MovieFeedbackProtection: @unchecked Sendable {
    private let lock = NSLock()
    private var available: Bool
    private let center: NotificationCenter
    private var observers: [NSObjectProtocol] = []

    @MainActor
    init(initiallyAvailable: Bool, center: NotificationCenter = .default) {
        self.center = center
        available = initiallyAvailable
        observers.append(center.addObserver(forName: UIApplication.protectedDataWillBecomeUnavailableNotification,
            object: nil, queue: nil) { [weak self] _ in self?.setAvailable(false) })
        observers.append(center.addObserver(forName: UIApplication.protectedDataDidBecomeAvailableNotification,
            object: nil, queue: nil) { [weak self] _ in self?.setAvailable(true) })
    }

    deinit {
        for observer in observers { center.removeObserver(observer) }
    }

    var isAvailable: Bool { lock.withLock { available } }

    private func setAvailable(_ value: Bool) {
        lock.withLock { available = value }
    }
}
