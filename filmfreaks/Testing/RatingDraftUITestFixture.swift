#if DEBUG
import Foundation
import Combine

@MainActor
final class RatingDraftUITestFixture: ObservableObject {
    let movieStore: MovieStore
    let userStore: UserStore
    let displaySettings: DisplaySettings
    let draftStore: RatingDraftStore
    let failureMessage: String?
    let initialDetailOpenCount: Int
    @Published var hidesPrimaryMovie = false
    @Published var sortsDescending = false

    init() {
        let rootURL = RatingDraftUITestConfiguration.rootURL
        let defaults = RatingDraftUITestConfiguration.defaults
        let fileAccess = RatingDraftUITestCacheFileAccess()
        let persistence = PersistenceManager(baseDir: rootURL, userDefaults: defaults, fileAccess: fileAccess)
        var preparationError: String?
        do {
            for groupId in [nil, Optional(Self.otherGroupID)] {
                if try persistence.loadMoviesStrict(groupId: groupId).isEmpty {
                    try persistence.saveMoviesImmediately(Self.seedMovies(groupId: groupId), groupId: groupId)
                }
            }
        } catch { preparationError = error.localizedDescription }
        let dependencies = MovieStoreDependencies(
            persistence: persistence, defaults: defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false
        )
        movieStore = MovieStore(useCloud: false, dependencies: dependencies)
        userStore = UserStore(testUsers: Self.members, selectedUser: Self.members[0])
        userStore.currentGroupId = movieStore.currentGroupId
        displaySettings = DisplaySettings(defaults: defaults)
        draftStore = RatingDraftStore(rootURL: rootURL)
        failureMessage = preparationError
        initialDetailOpenCount = OnboardingProgress.getDetailOpenCount(forGroupId: movieStore.currentGroupId)
        // Use the durable queue with a transport that cannot contact CloudKit.
        if RatingDraftUITestConfiguration.simulatesPendingSync {
            movieStore.configureRatingSync(transport: RatingDraftUITestOfflineTransport())
            movieStore.restoreAllPendingRatings()
        }
        fileAccess.setFailWrites(RatingDraftUITestConfiguration.simulatesLocalFailure)
    }

    var primaryMovie: Movie? { movieStore.movies.first { $0.id == Self.movieID } }
    var items: [ContentMovieItem] {
        let visible = movieStore.movies.filter { !hidesPrimaryMovie || $0.id != Self.movieID }
        return visible.sorted { sortsDescending ? $0.title > $1.title : $0.title < $1.title }
            .map(ContentMovieItem.init(movie:))
    }

    func refreshPrimaryMovie() {
        guard let index = movieStore.movies.firstIndex(where: { $0.id == Self.movieID }) else { return }
        var refreshed = movieStore.movies[index]
        refreshed.title = "Entwurf nach Refresh"
        movieStore.movies[index] = refreshed
        movieStore.movies.reverse()
    }

    func switchMember() {
        let current = userStore.selectedUser?.id
        userStore.selectedUser = userStore.users.first { $0.id != current }
    }

    func renameMember() {
        guard var member = userStore.selectedUser,
              let index = userStore.users.firstIndex(where: { $0.id == member.id }) else { return }
        member.name += " umbenannt"
        userStore.users[index] = member
        userStore.selectedUser = member
    }

    func switchGroup() {
        if movieStore.currentGroupId == nil {
            userStore.currentGroupId = Self.otherGroupID
            movieStore.joinGroup(withInviteCode: Self.otherGroupID)
        } else {
            userStore.currentGroupId = nil
            movieStore.activateLocalGroup()
        }
        hidesPrimaryMovie = false
    }

    static let movieID = UUID(uuidString: "ACBAE11B-5771-45BC-A658-C6BC9BD88194")!
    static let secondMovieID = UUID(uuidString: "EF5F5377-261F-4627-9502-512BA103488E")!
    static let otherGroupID = "rating-ui-other-group"
    private static let members = [
        User(id: UUID(uuidString: "A69E9B74-0190-42AA-9CA8-47E5632FB08C")!, name: "Offline-Testmitglied"),
        User(id: UUID(uuidString: "87D29046-B607-4261-965D-91CC13F4519C")!, name: "Zweites Testmitglied")
    ]

    private static func seedMovies(groupId: String?) -> [Movie] {
        var movies = [
            Movie(id: movieID, title: "Entwurf fortsetzen", year: "2026"),
            Movie(id: secondMovieID, title: "Zweiter Film", year: "2025")
        ]
        for index in movies.indices { movies[index].groupId = groupId }
        return movies
    }
}
#endif
