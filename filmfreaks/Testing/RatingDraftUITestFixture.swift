#if DEBUG
import Foundation
import Combine

@MainActor
final class RatingDraftUITestFixture: ObservableObject {
    let movieStore: MovieStore
    let userStore: UserStore
    let movieFeedback: MovieFeedbackStore
    let displaySettings: DisplaySettings
    let draftStore: RatingDraftStore
    private let draftFileAccess: RatingDraftUITestDraftFileAccess
    private let cacheFileAccess: RatingDraftUITestCacheFileAccess
    var draftMutations: Int { draftFileAccess.mutationAttempts }
    var cacheWrites: Int { cacheFileAccess.writeAttempts }
    let failureMessage: String?
    let initialDetailOpenCount: Int
    @Published var hidesPrimaryMovie = false
    @Published var sortsDescending = false
    @Published var watchedSort = MovieSortOption.dateNewest
    @Published var backlogSort = MovieSortOption.addedNewest
    @Published var personalFilter = ContentPersonalRatingFilter.all
    @Published var showsBacklog = false
    @Published var searchText = ""
    @Published var filterByUser: User?
    @Published var showsMemberPicker = false
    @Published var showsGroupPicker = false
    @Published var showsActivity = false
    @Published private(set) var deletionFeedback: String?
    @Published private(set) var failsDraftWrites = false

    init() {
        let rootURL = RatingDraftUITestConfiguration.rootURL
        let defaults = RatingDraftUITestConfiguration.defaults
        let fileAccess = RatingDraftUITestCacheFileAccess()
        cacheFileAccess = fileAccess
        let draftAccess = RatingDraftUITestDraftFileAccess()
        draftFileAccess = draftAccess
        let persistence = PersistenceManager(baseDir: rootURL, userDefaults: defaults, fileAccess: fileAccess)
        var preparationError: String?
        do {
            for groupId in [nil, Optional(Self.otherGroupID)] {
                if try persistence.loadMoviesStrict(groupId: groupId).isEmpty {
                    try persistence.saveMoviesImmediately(Self.seedMovies(groupId: groupId), groupId: groupId)
                }
                if try persistence.loadBacklogMoviesStrict(groupId: groupId).isEmpty {
                    try persistence.saveBacklogMoviesImmediately(Self.seedBacklog(groupId: groupId), groupId: groupId)
                }
            }
        } catch { preparationError = error.localizedDescription }
        let dependencies = MovieStoreDependencies(
            persistence: persistence, defaults: defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false
        )
        movieStore = MovieStore(useCloud: false, dependencies: dependencies)
        userStore = UserStore(
            testUsers: Self.members,
            selectedUser: RatingDraftUITestConfiguration.startsWithoutProfile ? nil : Self.members[0]
        )
        userStore.currentGroupId = movieStore.currentGroupId
        userStore.activate(context: movieStore.ratingWriteContext)
        movieFeedback = MovieFeedbackStore(movies: movieStore, users: userStore,
            disk: MovieFeedbackDisk(root: rootURL, allowsAccess: { DataSafetyRuntime.requiresIsolation }))
        displaySettings = DisplaySettings(defaults: defaults)
        draftStore = RatingDraftStore(
            rootURL: rootURL, fileAccess: draftAccess,
            debounce: RatingDraftUITestConfiguration.holdsDraftCheckpoint ? 60 : 0.3
        )
        if RatingDraftUITestConfiguration.holdsDraftCheckpoint { draftAccess.holdCheckpoints() }
        if RatingDraftUITestConfiguration.holdsDraftCleanup { draftAccess.holdCleanup() }
        failureMessage = preparationError
        initialDetailOpenCount = OnboardingProgress.getDetailOpenCount(forGroupId: movieStore.currentGroupId)
        // Use the durable queue with a transport that cannot contact CloudKit.
        if RatingDraftUITestConfiguration.simulatesPendingSync {
            movieStore.configureRatingSync(transport: RatingDraftUITestOfflineTransport())
            movieStore.restoreAllPendingRatings()
        }
        fileAccess.setFailWrites(RatingDraftUITestConfiguration.simulatesLocalFailure)
        if let preset = RatingDraftUITestConfiguration.detailCinemaPreset ?? RatingDraftUITestConfiguration.editorCinemaPreset {
            displaySettings.applyPreset(preset)
        }
    }

    var primaryMovie: Movie? { movieStore.movies.first { $0.id == Self.movieID } }

    var groupDisplayName: String? {
        guard movieStore.currentGroupId != nil else { return nil }
        return RatingDraftUITestConfiguration.usesLongContextNames
            ? "Gemeinsamer Filmclub mit einem besonders langen Gruppennamen für den schmalen Bildschirm"
            : "Offline-Testgruppe"
    }

    var personFilter: User? {
        guard let selectedId = filterByUser?.id else { return nil }
        return userStore.users.first { $0.id == selectedId }
    }

    func selectMember(_ id: UUID) {
        guard userStore.currentGroupId == movieStore.currentGroupId,
              let member = userStore.users.first(where: { $0.id == id }) else { return }
        userStore.selectedUser = member
        showsMemberPicker = false
    }

    func deleteSelectedRating() async {
        guard let member = userStore.selectedUser else { return }
        let result = await movieStore.deleteRating(
            for: Self.movieID, reviewerId: member.id, context: movieStore.ratingWriteContext
        )
        deletionFeedback = result.feedbackText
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

    func toggleDraftWriteFailure() {
        failsDraftWrites.toggle()
        draftFileAccess.setFailWrites(failsDraftWrites)
    }

    func releaseDraftOperations() { draftFileAccess.releaseOperations() }

    var submittedPrimaryRating: Rating? {
        primaryMovie?.ratings.first { $0.reviewerId == Self.members[0].id }
    }

    var submittedScoresDescription: String {
        guard let rating = submittedPrimaryRating else { return "Keine Kriterien" }
        return RatingCriterion.allCases.map { "\($0.rawValue)=\(rating.scores[$0] ?? 0)" }.joined(separator: ";")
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
        userStore.activate(context: movieStore.ratingWriteContext)
        hidesPrimaryMovie = false
        personalFilter = .all
    }

    static let movieID = UUID(uuidString: "ACBAE11B-5771-45BC-A658-C6BC9BD88194")!
    static let secondMovieID = UUID(uuidString: "EF5F5377-261F-4627-9502-512BA103488E")!
    static let backlogMovieID = UUID(uuidString: "C3B6B464-4F8A-40D6-A45C-267CB5709062")!
    static let secondBacklogMovieID = UUID(uuidString: "9AC51C5E-F641-4CCD-BBED-FA9D5A713E2A")!
    static let otherGroupID = "rating-ui-other-group"
    static let reviewID = UUID(uuidString: "1F34545B-B123-43BE-B24A-2B3DC482FF84")!
    private static var members: [User] { [
        User(id: UUID(uuidString: "A69E9B74-0190-42AA-9CA8-47E5632FB08C")!, name: RatingDraftUITestConfiguration.usesLongContextNames
             ? "Offline-Testmitglied mit einem besonders langen Anzeigenamen"
             : "Offline-Testmitglied"),
        User(id: UUID(uuidString: "87D29046-B607-4261-965D-91CC13F4519C")!, name: "Zweites Testmitglied")
    ] }

    private static func seedBacklog(groupId: String?) -> [Movie] {
        var first = Movie(id: backlogMovieID, title: "Backlog-Testfilm", year: "2024")
        first.groupId = groupId
        first.suggestedBy = members[1].name
        if RatingDraftUITestConfiguration.usesDetailHierarchy && RatingDraftUITestConfiguration.detailCinemaPreset == nil {
            first.title = MovieDetailUITestMetadata.title
            first.tmdbId = MovieDetailUITestMetadata.movieID
            MovieMetadataLoadedMoviePatch(details: MovieDetailUITestMetadata.details(id: MovieDetailUITestMetadata.movieID))
                .apply(to: &first)
        }
        guard RatingDraftUITestConfiguration.usesCompactLists else { return [first] }
        first.addedAt = Date(timeIntervalSince1970: 100)
        var second = Movie(id: secondBacklogMovieID, title: "Anderer Backlogfilm", year: "1999")
        second.groupId = groupId
        second.suggestedBy = members[0].name
        second.addedAt = Date(timeIntervalSince1970: 200)
        return [first, second]
    }

    private static func seedMovies(groupId: String?) -> [Movie] {
        var movies = [
            Movie(id: movieID, title: "Entwurf fortsetzen", year: "2026"),
            Movie(id: secondMovieID, title: "Zweiter Film", year: "2025")
        ]
        if RatingDraftUITestConfiguration.usesCompactLists {
            movies[0].watchedDate = Date(timeIntervalSince1970: 100)
            movies[1].watchedDate = Date(timeIntervalSince1970: 200)
            movies[0].tmdbRating = 7.8
        }
        if RatingDraftUITestConfiguration.seedsCriteria {
            movies[0].ratings = [Rating(
                reviewerId: members[0].id, reviewerName: members[0].name,
                scores: [.action: 3, .suspense: 2, .emotion: 1, .humor: 2, .music: 3, .ambition: 1, .erotic: 2],
                comment: "Bereits gespeichert.", fazitScore: 6
            )]
        }
        if RatingDraftUITestConfiguration.seedsGroupReview {
            var rating = Rating(
                reviewerId: members[1].id, reviewerName: members[1].name,
                scores: [.suspense: 3, .music: 2],
                comment: "Ein sorgfältig erzählter Film.\n\n" + String(repeating: "Die Figuren und die Musik bleiben in Erinnerung. ", count: 24)
                    + "\n\nLetzter Absatz der vollständigen Rezension.",
                fazitScore: 8
            )
            rating.id = reviewID
            movies[0].ratings.append(rating)
        }
        if RatingDraftUITestConfiguration.usesDetailHierarchy {
            movies[0].title = MovieDetailUITestMetadata.title
            movies[0].tmdbId = MovieDetailUITestMetadata.movieID
            movies[0].watchedDate = RatingDraftUITestConfiguration.usesUnknownWatchedDate
                ? nil : Date(timeIntervalSince1970: 1_700_000_000)
            movies[0].watchedLocation = "Heimkino"
            movies[0].suggestedBy = members[0].name
            MovieMetadataLoadedMoviePatch(details: MovieDetailUITestMetadata.details(id: MovieDetailUITestMetadata.movieID))
                .apply(to: &movies[0])
        }
        for index in movies.indices { movies[index].groupId = groupId }
        return movies
    }
}
#endif
