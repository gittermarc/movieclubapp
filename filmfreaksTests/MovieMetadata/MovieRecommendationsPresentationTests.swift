import Testing
@testable import filmfreaks

struct MovieRecommendationsPresentationTests {

    @Test func hidingBeforeTheLimitPromotesTheThirteenthMovieWithoutChangingEitherSource() throws {
        let originals = (1..<14).map { MovieMetadataTestFixtures.makeMovieResult(id: $0, title: "Film \($0)") }
        let page = [originals[0]] + originals + [originals[12]]
        for source in [MovieMetadataRecommendationSource.similar, .recommendations] {
            let first = try #require(MovieRecommendationsPresentation.make(
                recommendations: page, source: source, currentTMDbId: 42, watchedMovies: [], backlogMovies: []
            ))
            let next = try #require(MovieRecommendationsPresentation.make(
                recommendations: page, source: source, currentTMDbId: 42, watchedMovies: [], backlogMovies: [],
                hiddenIDs: [1]
            ))
            #expect(first.items.map(\.id) == Array(1..<13))
            #expect(next.items.map(\.id) == Array(2..<14))
            #expect(next.subtitle == first.subtitle)
        }
    }

    @Test func hidingLastSuggestionDoesNotFilterACollectionOrBypassMembershipOnUndo() throws {
        let result = MovieMetadataTestFixtures.makeMovieResult(id: 70)
        let backlog = Movie(title: result.title, year: "2017", tmdbId: result.id)
        let filtered = MovieRecommendationsPresentation.make(
            recommendations: [result], source: .similar, currentTMDbId: 42, watchedMovies: [],
            backlogMovies: [], hiddenIDs: [70]
        )
        #expect(filtered == nil)

        let details = MovieMetadataTestFixtures.makeCollectionDetails(parts: [
            TMDbCollectionPart(id: 42, title: "Arrival", release_date: "2016-11-10",
                               poster_path: nil, backdrop_path: nil, vote_average: 8.0),
            TMDbCollectionPart(id: 70, title: result.title, release_date: result.release_date,
                               poster_path: nil, backdrop_path: nil, vote_average: 7.3)
        ])
        let collection = try #require(MovieCollectionPresentation.make(
            collectionDetails: details, currentTMDbId: 42, watchedMovies: [], backlogMovies: [backlog]
        ))
        #expect(collection.items.map(\.id) == [42, 70])
        #expect(collection.items.last?.membershipState == .backlog)
        let afterUndo = MovieRecommendationsPresentation.make(
            recommendations: [result], source: .similar, currentTMDbId: 42, watchedMovies: [],
            backlogMovies: [backlog], hiddenIDs: []
        )
        #expect(afterUndo == nil)
    }

    @Test func recommendationsFilterCurrentDuplicatesWatchedAndBacklog() throws {
        let watchedMovie = Movie(title: "Watched", year: "2018", tmdbId: 80)
        let backlogMovie = Movie(title: "Backlog", year: "2019", tmdbId: 81)
        let recommendations = [
            MovieMetadataTestFixtures.makeMovieResult(id: 42, title: "Current", releaseDate: "2016-01-01"),
            MovieMetadataTestFixtures.makeMovieResult(id: 70, title: "Fresh", releaseDate: "2017-01-01"),
            MovieMetadataTestFixtures.makeMovieResult(id: 70, title: "Fresh Duplicate", releaseDate: "2017-02-01"),
            MovieMetadataTestFixtures.makeMovieResult(id: 80, title: "Watched", releaseDate: "2018-01-01"),
            MovieMetadataTestFixtures.makeMovieResult(id: 81, title: "Backlog", releaseDate: "2019-01-01"),
            MovieMetadataTestFixtures.makeMovieResult(id: 82, title: "Another Fresh", releaseDate: "2020-01-01")
        ]

        let presentation = try #require(
            MovieRecommendationsPresentation.make(
                recommendations: recommendations,
                source: .recommendations,
                currentTMDbId: 42,
                watchedMovies: [watchedMovie],
                backlogMovies: [backlogMovie]
            )
        )

        #expect(presentation.items.map(\.id) == [70, 82])
        #expect(presentation.subtitle == nil)
    }

    @Test func similarSourceGetsSmallSubtitle() throws {
        let presentation = try #require(
            MovieRecommendationsPresentation.make(
                recommendations: [
                    MovieMetadataTestFixtures.makeMovieResult(id: 70, title: "Fresh")
                ],
                source: .similar,
                currentTMDbId: 42,
                watchedMovies: [],
                backlogMovies: []
            )
        )

        #expect(presentation.title == "Mehr wie dieser Film")
        #expect(presentation.subtitle == "Ähnliche Filme")
    }

    @Test func allKnownRecommendationsReturnNil() {
        let watchedMovie = Movie(title: "Watched", year: "2018", tmdbId: 80)
        let presentation = MovieRecommendationsPresentation.make(
            recommendations: [
                MovieMetadataTestFixtures.makeMovieResult(id: 80, title: "Watched", releaseDate: "2018-01-01")
            ],
            source: .recommendations,
            currentTMDbId: 42,
            watchedMovies: [watchedMovie],
            backlogMovies: []
        )

        #expect(presentation == nil)
    }
}
