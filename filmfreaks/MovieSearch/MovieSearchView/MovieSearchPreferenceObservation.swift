import Combine
import Foundation
internal import SwiftUI

/// One effective filter per mounted search. A single provider edit can arrive
/// through several channels. Unrelated defaults writes must not replace waiters.
struct MovieSearchPreferenceObservation: ViewModifier {
    private let collection: MovieSearchCollection
    private let defaults: UserDefaults
    private let request: @MainActor () -> Void
    @AppStorage private var region: String
    @State private var previous: MovieSearchDiscoveryPreferences?

    init(collection: MovieSearchCollection, defaults: UserDefaults, request: @escaping @MainActor () -> Void) {
        self.collection = collection
        self.defaults = defaults
        self.request = request
        _region = AppStorage(wrappedValue: WatchProvidersRegionSettings.deviceRegionCode(),
                             WatchProvidersRegionSettings.storageKey, store: defaults)
    }

    func body(content: Content) -> some View {
        content
            // The existing appearance and resume paths own the initial read.
            .onAppear { previous = collection.discoveryPreferences(defaults: defaults) }
            .onChange(of: region) { _, _ in checkPreferences() }
            .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
                .merge(with: NotificationCenter.default.publisher(for: .watchProviderPreferencesDidChange))
                .receive(on: DispatchQueue.main)) { _ in
                checkPreferences()
            }
    }

    private func checkPreferences() {
        guard let last = previous else { return }
        let current = collection.discoveryPreferences(defaults: defaults)
        guard current != last else { return }
        previous = current
        request()
    }
}
