import Combine
import Foundation

/// Lazily owned by one AppShellState. The settings host starts this after
/// entering its target. This object never changes tabs, paths or presentation.
@MainActor
final class CollectionExportWindow {
    private weak var navigation: AppShellState?
    private var subscriptions = Set<AnyCancellable>()
    private var ending = false
    private(set) var opening: CollectionExportOpening?

    init(navigation: AppShellState) {
        self.navigation = navigation
    }

    func begin(
        movies: MovieStore, users: UserStore, groups: CloudKitGroupStore?,
        expected: MovieRatingWriteContext, time: @escaping @MainActor () -> CollectionExportTime,
        writer: CollectionExportWriter = .standard, byteLimit: Int = CollectionExportFile.defaultByteLimit
    ) -> CollectionExportOpening? {
        guard opening == nil, let navigation, navigation.selectedTab == .settings,
              navigation.context == expected, navigation.presentation == nil,
              movies.ratingWriteContext == expected else { return nil }
        let path = navigation.settingsPath
        let value = CollectionExportOpening(
            movies: movies, users: users, groups: groups, expected: expected,
            time: time, writer: writer, byteLimit: byteLimit,
            ownsTarget: { [weak self, weak navigation] id in
                guard let navigation, self?.opening?.id == id else { return false }
                return navigation.selectedTab == .settings && navigation.settingsPath == path
                    && navigation.context == expected && navigation.presentation == nil
            }
        )
        opening = value
        let id = value.id
        @MainActor func watch<Value: Equatable>(_ publisher: Published<Value>.Publisher, original: Value) {
            publisher.dropFirst().sink { [weak self] next in
                if next != original { self?.end(id: id) }
            }.store(in: &subscriptions)
        }
        watch(navigation.$selectedTab, original: .settings)
        watch(navigation.$settingsPath, original: path)
        watch(navigation.$context, original: navigation.context)
        watch(navigation.$presentation, original: nil)
        return value
    }

    func end(id: UUID) {
        guard !ending, let current = opening, current.id == id else { return }
        ending = true
        defer { ending = false }
        subscriptions.removeAll()
        current.leaveTarget()
        opening = nil
    }

    deinit {
        // A retained callback may outlive the shell. Its weak authority is
        // already gone. Also cancel a writer currently suspended in that case.
        if let opening {
            Task { @MainActor [weak opening] in opening?.close() }
        }
    }
}
