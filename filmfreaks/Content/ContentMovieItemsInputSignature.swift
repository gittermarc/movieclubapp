import Foundation

/// The small part of a snapshot request needed to gate header counts before
/// an onChange callback submits its next build. Movie arrays stay out of rendering.
nonisolated struct ContentMovieItemsQuerySignature: Equatable, Sendable {
    let watchedMovieCount: Int
    let backlogMovieCount: Int
    let watchedSearchText: String
    let backlogSearchText: String
    let filterByUser: User?
    let sort: MovieSortOption
    let backlogSort: MovieSortOption
    let ratingDisplayMode: RatingDisplayMode
    let showTMDbRatingsInLists: Bool
    let personalContext: ContentPersonalRatingContext
    let personalFilter: ContentPersonalRatingFilter
    let backlogTaste: ContentBacklogTaste?
    // Independent snapshot callers do not have a MovieStore revision.
    // Only they need the exact content key here. Live views use the token.
    let unversionedInput: ContentMovieItemsInputSignature?
}

nonisolated struct ContentMovieItemsInputSignature: Equatable, Sendable {
    private let watchedMovies: [ContentMovieItemsMovieSignature]
    private let backlogMovies: [ContentMovieItemsMovieSignature]
    private let watchedSearchText: String
    private let backlogSearchText: String
    private let filterUserId: UUID?
    private let filterUserName: String?
    private let sort: MovieSortOption
    private let backlogSort: MovieSortOption
    private let ratingDisplayMode: RatingDisplayMode
    private let showTMDbRatingsInLists: Bool
    private let personalContext: ContentPersonalRatingContext
    private let personalFilter: ContentPersonalRatingFilter
    private let profile: ContentBacklogTaste?
    private let watchedFacts: [ContentBacklogMovieFacts]?
    private let backlogFacts: [ContentBacklogMovieFacts]?

    init(inputs: ContentMovieItemsModel.Inputs) {
        self.watchedMovies = inputs.watchedMovies.map(ContentMovieItemsMovieSignature.init)
        self.backlogMovies = inputs.backlogMovies.map(ContentMovieItemsMovieSignature.init)
        self.watchedSearchText = inputs.watchedSearchText
        self.backlogSearchText = inputs.backlogSearchText
        self.filterUserId = inputs.filterByUser?.id
        self.filterUserName = inputs.filterByUser?.name
        self.sort = inputs.sort
        self.backlogSort = inputs.backlogSort
        self.ratingDisplayMode = inputs.ratingDisplayMode
        self.showTMDbRatingsInLists = inputs.showTMDbRatingsInLists
        self.personalContext = inputs.personalContext
        self.personalFilter = inputs.personalFilter
        self.profile = inputs.backlogTaste?.profile
        self.watchedFacts = inputs.backlogTaste == nil ? nil : inputs.watchedMovies.map(ContentBacklogMovieFacts.init)
        self.backlogFacts = inputs.backlogTaste == nil ? nil : inputs.backlogMovies.map(ContentBacklogMovieFacts.init)
    }
}

/// Fields not already covered by the search, display and rating signatures.
/// The order of ratings matters to PR01 when timestamps are identical.
nonisolated private struct ContentBacklogMovieFacts: Equatable, Sendable {
    let groupID: String?
    let tmdbID: Int?
    let genreIDs: [Int]
    let keywordIDs: [Int]
    let ratingDates: [Date?]

    init(_ movie: Movie) {
        groupID = movie.groupId
        tmdbID = movie.tmdbId
        genreIDs = movie.genreIds ?? []
        keywordIDs = movie.keywordIds ?? []
        ratingDates = movie.ratings.map(\.updatedAt)
    }
}

nonisolated private struct ContentMovieItemsMovieSignature: Equatable, Sendable {
    let id: UUID
    let title: String
    let year: String
    let tmdbRating: Double?
    let ratings: [ContentMovieItemsRatingSignature]
    let posterPath: String?
    let watchedDate: Date?
    let addedAt: Date?
    let watchedLocation: String?
    let suggestedBy: String?
    let cast: [ContentMovieItemsPersonSignature]
    let directors: [ContentMovieItemsPersonSignature]
    let genres: [String]
    let keywords: [String]

    init(movie: Movie) {
        self.id = movie.id
        self.title = movie.title
        self.year = movie.year
        self.tmdbRating = movie.tmdbRating
        self.ratings = movie.ratings.map(ContentMovieItemsRatingSignature.init)
        self.posterPath = movie.posterPath
        self.watchedDate = movie.watchedDate
        self.addedAt = movie.addedAt
        self.watchedLocation = movie.watchedLocation
        self.suggestedBy = movie.suggestedBy
        self.cast = (movie.cast ?? []).map(ContentMovieItemsPersonSignature.init)
        self.directors = (movie.directors ?? []).map(ContentMovieItemsPersonSignature.init)
        self.genres = movie.genres ?? []
        self.keywords = movie.keywords ?? []
    }
}

nonisolated private struct ContentMovieItemsRatingSignature: Equatable, Sendable {
    let id: UUID
    let reviewerId: UUID?
    let reviewerName: String
    let scores: [RatingCriterion: Int]
    let fazitScore: Int?
    let comment: String?

    init(rating: Rating) {
        self.id = rating.id
        self.reviewerId = rating.reviewerId
        self.reviewerName = rating.reviewerName
        self.scores = rating.scores
        self.fazitScore = rating.fazitScore
        self.comment = rating.comment
    }
}

nonisolated private struct ContentMovieItemsPersonSignature: Equatable, Sendable {
    let personId: Int
    let name: String

    init(member: CastMember) {
        self.personId = member.personId
        self.name = member.name
    }
}
