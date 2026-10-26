internal import SwiftUI

/// Embeddable collection content. App presentation and refresh stay with its host.
struct MovieLibraryView: View {
    let draftStore: RatingDraftStore?
    let onAction: (MovieLibraryAction) -> Void
    let onRefresh: () async -> Void

    init(
        draftStore: RatingDraftStore? = nil,
        onAction: @escaping (MovieLibraryAction) -> Void,
        onRefresh: @escaping () async -> Void
    ) {
        self.draftStore = draftStore
        self.onAction = onAction
        self.onRefresh = onRefresh
    }

    @EnvironmentObject var movieStore: MovieStore
    @EnvironmentObject var userStore: UserStore
    @EnvironmentObject var networkMonitor: NetworkMonitor
    @EnvironmentObject var displaySettings: DisplaySettings

    @State var selectedMode: MovieListMode = .watched
    @State var filterByUser: User? = nil
    @State var personalRatingFilter: ContentPersonalRatingFilter = .all
    @State var watchedSort: MovieSortOption = .dateNewest
    @State var backlogSort: MovieSortOption = .addedNewest

    // MARK: - Derived list/grid items (off render path)
    @StateObject var movieItemsModel = ContentMovieItemsModel()

    // MARK: - In-List Search (Watched/Backlog)
    @State var watchedSearchText: String = ""
    @State var backlogSearchText: String = ""
    @FocusState var listSearchIsFocused: Bool

    // MARK: - View Style
    @AppStorage("ContentView_ViewStyle", store: DataSafetyRuntime.defaults) var viewStyleRaw: String = MovieViewStyle.cards.rawValue


    var hasAnyMoviesInCurrentGroup: Bool {
        !movieStore.movies.isEmpty || !movieStore.backlogMovies.isEmpty
    }

    var body: some View {
        applyingLibraryObservers(to: libraryContent)
    }
}
