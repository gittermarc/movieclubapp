import Combine
import Foundation

/// The existing form forwards store changes to SwiftUI. Count the relevant
/// publications synchronously too, including a change and immediate reversal.
/// No per-film observation or lifetime beyond the original editor.
@MainActor
final class MovieNightPickerChanges {
    private(set) var revision: UInt64 = 0
    private var observations: [AnyCancellable] = []

    init(nights: MovieNightStore, users: UserStore, observesPresets: Bool) {
        observe(nights.$responsesByGroup)
        observe(nights.$eventsByGroup)
        observe(users.$users)
        if observesPresets { observe(nights.$presetsByGroup) }
    }

    func advance() { revision &+= 1 }

    private func observe<Value>(_ publisher: Published<Value>.Publisher) {
        observations.append(publisher.dropFirst().sink { [weak self] _ in self?.advance() })
    }
}
