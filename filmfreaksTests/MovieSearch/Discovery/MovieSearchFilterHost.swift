#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import UIKit
@testable import filmfreaks

/// Mount the production preference observer with the very same isolated
/// defaults suite used by both the search binding and DisplaySettings.
@MainActor
final class MovieSearchFilterHost {
    private let window: MovieSearchClubTestWindow
    let display: DisplaySettings
    let appearance = AppearanceHostProbe()
    private var loads: [Task<Void, Never>] = []
    private var completed = 0
    var requests: Int { loads.count }

    init(_ window: MovieSearchClubTestWindow) {
        self.window = window
        display = DisplaySettings(defaults: window.store.defaults)
        display.applyPreset(.redCarpet)
    }

    func mount() throws -> UIWindow {
        let observer = MovieSearchPreferenceObservation(collection: window.collection,
                                                        defaults: window.store.defaults) { [weak self] in
            guard let self else { return }
            self.loads.append(Task { @MainActor [weak self, window = self.window] in
                await window.load()
                self?.completed += 1
            })
        }
        return try appearance.mount(AppearanceHostedPage(sink: appearance)
            .modifier(observer)
            .movieClubAppearance(display)
            .environment(\.colorScheme, .dark))
    }

    func waitUntilMounted() async throws {
        try await dataSafetyEventually("Die lokale Suchansicht muss mit Red Carpet montiert sein.") {
            self.appearance.sample?.canvas == [27, 11, 20]
        }
    }

    func signalDefaults() async {
        NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: window.store.defaults)
        // Cross the observer's delivery queue before asserting a zero count.
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            DispatchQueue.main.async { continuation.resume() }
        }
    }

    func waitForLoads(_ count: Int) async throws {
        try await dataSafetyEventually("Alle beobachteten Änderungen müssen abgearbeitet sein.") {
            self.completed >= count && self.completed == self.requests
        }
    }

    func close(_ host: UIWindow) {
        appearance.close(host)
        for task in loads { task.cancel() }
    }
}
#endif
