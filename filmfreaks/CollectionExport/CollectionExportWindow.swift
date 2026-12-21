import Combine
import Foundation

/// Lazily owned by one AppShellState. The settings host starts this after
/// entering its target. This object never changes tabs, paths or presentation.
@MainActor
final class CollectionExportWindow: ObservableObject {
    let objectWillChange = ObservableObjectPublisher()
    private var revision = UUID()
    private weak var navigation: AppShellState?
    private var subscriptions = Set<AnyCancellable>()
    private var ending = false
    private(set) var opening: CollectionExportOpening?

    init(navigation: AppShellState) {
        self.navigation = navigation
    }

    /// A rapid departure and return can be coalesced by SwiftUI. The window
    /// still consumed the old authorization synchronously in its subscriptions.
    func destinationID(for context: MovieRatingWriteContext) -> UUID? {
        guard let navigation, navigation.settingsPath == [.collectionExport],
              navigation.selectedTab == .settings, navigation.context == context,
              navigation.presentation == nil, navigation.pendingIntent == nil,
              navigation.feedbackMessage == nil else { return nil }
        return revision
    }

    func mount(
        _ id: UUID, movies: MovieStore, users: UserStore, groups: CloudKitGroupStore,
        dependencies: CollectionExportDependencies
    ) {
        let context = movies.ratingWriteContext
        guard !Task.isCancelled, destinationID(for: context) == id, opening == nil else { return }
        _ = begin(movies: movies, users: users, groups: groups, expected: context,
                  time: dependencies.time, writer: dependencies.writer)
    }

    func begin(
        movies: MovieStore, users: UserStore, groups: CloudKitGroupStore?,
        expected: MovieRatingWriteContext, time: @escaping @MainActor () -> CollectionExportTime,
        writer: CollectionExportWriter = .standard, byteLimit: Int = CollectionExportFile.defaultByteLimit
    ) -> CollectionExportOpening? {
        guard !ending, opening == nil, let navigation, navigation.selectedTab == .settings,
              navigation.pendingIntent == nil, navigation.feedbackMessage == nil,
              navigation.context == expected, navigation.presentation == nil,
              movies.ratingWriteContext == expected else { return nil }
        let path = navigation.settingsPath
        let target = revision
        let value = CollectionExportOpening(
            movies: movies, users: users, groups: groups, expected: expected,
            time: time, writer: writer, byteLimit: byteLimit,
            isShareTarget: { [weak self] in self?.destinationID(for: expected) == target },
            ownsTarget: { [weak self, weak navigation] id in
                guard let navigation, self?.opening?.id == id else { return false }
                return navigation.selectedTab == .settings && navigation.settingsPath == path
                    && navigation.context == expected && navigation.presentation == nil
                    && navigation.pendingIntent == nil && navigation.feedbackMessage == nil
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
        watch(navigation.$pendingIntent, original: nil)
        watch(navigation.$feedbackMessage, original: nil)
        objectWillChange.send()
        return value
    }

    func end(id: UUID) {
        guard !ending, let current = opening, current.id == id else { return }
        ending = true
        defer { ending = false }
        subscriptions.removeAll()
        current.leaveTarget()
        opening = nil
        revision = UUID()
        objectWillChange.send()
    }

    deinit {
        // A retained callback may outlive the shell. Its weak authority is
        // already gone. Also cancel a writer currently suspended in that case.
        if let opening {
            Task { @MainActor [weak opening] in opening?.close() }
        }
    }
}
