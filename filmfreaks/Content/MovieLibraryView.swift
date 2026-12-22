internal import SwiftUI

/// Embeddable collection content. App presentation and refresh stay with its host.
struct MovieLibraryView: View {
    let draftStore: RatingDraftStore?
    let onAction: (MovieLibraryAction) -> Void
    let onRefresh: () async -> Void
    let onOpenMovie: ((AppMovieSelection) -> Void)?
    let navigationRequest: MovieLibraryNavigationRequest?

    init(
        draftStore: RatingDraftStore? = nil,
        onAction: @escaping (MovieLibraryAction) -> Void,
        onRefresh: @escaping () async -> Void,
        onOpenMovie: ((AppMovieSelection) -> Void)? = nil,
        navigationRequest: MovieLibraryNavigationRequest? = nil
    ) {
        self.draftStore = draftStore
        self.onAction = onAction
        self.onRefresh = onRefresh
        self.onOpenMovie = onOpenMovie
        self.navigationRequest = navigationRequest
    }

    @EnvironmentObject var movieStore: MovieStore
    @EnvironmentObject var userStore: UserStore
    @EnvironmentObject var networkMonitor: NetworkMonitor
    @EnvironmentObject var displaySettings: DisplaySettings
    private var appearanceReader = AppearancePaletteReader()

    @State var selectedMode: MovieListMode = .watched
    @State var filterByUser: User? = nil
    @State var personalRatingFilter: ContentPersonalRatingFilter = .all
    @State var watchedSort: MovieSortOption = .dateNewest
    @State var backlogSort: MovieSortOption = .addedNewest
    @State var clubOrderContext: MovieRatingWriteContext?

    // MARK: - Derived list/grid items (off render path)
    @StateObject var movieItemsModel = ContentMovieItemsModel()

    // MARK: - In-List Search (Watched/Backlog)
    @State var watchedSearchText: String = ""
    @State var backlogSearchText: String = ""
    @State var watchedScrollPositionID: UUID?
    @State var backlogScrollPositionID: UUID?
    @FocusState var listSearchIsFocused: Bool
    @State var lastAppliedNavigationRequestID: UUID?

    // MARK: - View Style
    @AppStorage("ContentView_ViewStyle", store: DataSafetyRuntime.defaults) var viewStyleRaw: String = MovieViewStyle.cards.rawValue


    var hasAnyMoviesInCurrentGroup: Bool {
        !movieStore.movies.isEmpty || !movieStore.backlogMovies.isEmpty
    }

    var body: some View {
        let surface = appearanceReader.customPalette(for: displaySettings)?.shellSurface
        applyingLibraryObservers(to: libraryContent(surface: surface))
            .background(surface?.canvas ?? Color.clear)
            .fontDesign(displaySettings.preferredFontDesign)
    }
}
