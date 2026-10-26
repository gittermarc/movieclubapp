import Foundation
import Combine

/// Window-owned observation only. The existing stores remain the sole domain
/// owners; queued notifications read their settled values on the next turn.
@MainActor
final class ContentActivitySourceBinding {
    private weak var movieStore: MovieStore?
    private weak var movieNightStore: MovieNightStore?
    private weak var userStore: UserStore?
    private weak var displaySettings: DisplaySettings?
    private let onChange: (ContentActivityPreviewModel.Inputs) -> Void
    private var observations: Set<AnyCancellable> = []
    private var refreshTask: Task<Void, Never>?

    init(movieStore: MovieStore, movieNightStore: MovieNightStore,
         userStore: UserStore, displaySettings: DisplaySettings,
         onChange: @escaping (ContentActivityPreviewModel.Inputs) -> Void) {
        self.movieStore = movieStore
        self.movieNightStore = movieNightStore
        self.userStore = userStore
        self.displaySettings = displaySettings
        self.onChange = onChange
        Publishers.Merge4(
            movieStore.objectWillChange, movieNightStore.objectWillChange,
            userStore.objectWillChange, displaySettings.objectWillChange
        )
        .sink { [weak self] _ in self?.scheduleRefresh() }
        .store(in: &observations)
    }

    var personalContext: ContentPersonalRatingContext {
        guard let movieStore, let userStore else { return .unavailable }
        return ContentPersonalRatingContext(
            groupId: movieStore.currentGroupId, userGroupId: userStore.currentGroupId,
            selectedUser: userStore.selectedUser, members: userStore.users,
            writeContext: movieStore.ratingWriteContext
        )
    }

    func matches(movieStore: MovieStore, movieNightStore: MovieNightStore,
                 userStore: UserStore, displaySettings: DisplaySettings) -> Bool {
        self.movieStore === movieStore && self.movieNightStore === movieNightStore
            && self.userStore === userStore && self.displaySettings === displaySettings
    }

    func refresh() {
        guard let movieStore, let movieNightStore, let displaySettings else { return }
        let group = (movieStore.currentGroupId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        onChange(.init(
            watchedMovies: movieStore.movies, backlogMovies: movieStore.backlogMovies,
            movieNightEvents: group.isEmpty ? [] : movieNightStore.activityByGroup[group] ?? [],
            ratingDisplayMode: displaySettings.ratingDisplayMode, personalContext: personalContext
        ))
    }

    private func scheduleRefresh() {
        guard refreshTask == nil else { return }
        refreshTask = Task { @MainActor [weak self] in
            await Task.yield()
            guard let self else { return }
            refreshTask = nil
            refresh()
        }
    }
}
