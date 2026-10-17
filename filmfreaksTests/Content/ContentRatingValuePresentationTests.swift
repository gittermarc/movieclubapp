import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ContentRatingValuePresentationTests {
    @Test func bothRatingModesUseTheActualWholeFilmSource() throws {
        let movie = Movie(title: "Gemischt", year: "2026", tmdbRating: 8.2, ratings: [
            Rating(reviewerName: "Kriterien", scores: [.action: 3]),
            Rating(reviewerName: "Fazit", scores: [:], fazitScore: 4),
            Rating(reviewerName: "Text", scores: [:], comment: "Nur Text")
        ])

        let criteria = try #require(make(movie, mode: .ratingAverage))
        let fazit = try #require(make(movie, mode: .fazitAverage))

        #expect(criteria.value == 10)
        #expect(criteria.source == .groupCriteria)
        #expect(fazit.value == 4)
        #expect(fazit.source == .groupFazit)
        #expect(criteria.source.title != fazit.source.title)
        #expect(criteria.accessibilityLabel.contains("Kriterien"))
        #expect(fazit.accessibilityLabel.contains("Fazit"))
    }

    @Test func fazitModeNamesItsCriteriaFallbackExplicitly() throws {
        let movie = Movie(title: "Legacy", year: "2026", tmdbRating: 1, ratings: [
            Rating(reviewerName: "Marc", scores: [.music: 3])
        ])
        let result = try #require(make(movie, mode: .fazitAverage))

        #expect(result.value == movie.groupAverage(for: .fazitAverage))
        #expect(result.source == .groupCriteriaFallback)
        #expect(result.source.title.contains("Fallback"))
        #expect(result.accessibilityLabel.contains("kein Fazit"))
    }

    @Test(arguments: RatingDisplayMode.allCases)
    func visibilitySettingsAreRespectedForEverySource(mode: RatingDisplayMode) {
        let numeric = Movie(title: "Bewertet", year: "2026", tmdbRating: 8.2, ratings: [
            Rating(reviewerName: "Marc", scores: [.music: 3], fazitScore: 7)
        ])
        let onlyTMDb = Movie(title: "TMDb", year: "2026", tmdbRating: 8.2)

        for showRatings in [false, true] {
            for showTMDb in [false, true] {
                let group = make(numeric, mode: mode, showRatings: showRatings, showTMDb: showTMDb)
                let fallback = make(onlyTMDb, mode: mode, showRatings: showRatings, showTMDb: showTMDb)

                #expect((group != nil) == showRatings)
                #expect((fallback != nil) == (showRatings && showTMDb))
                if let fallback {
                    #expect(fallback.value == 8.2)
                    #expect(fallback.source == .tmdb)
                    #expect(fallback.source.title == "TMDb")
                }
            }
        }
    }

    @Test(arguments: RatingDisplayMode.allCases)
    func textAndEmptyLegacyContributionsNeverInventANumericZero(mode: RatingDisplayMode) {
        let member = User(name: "Marc")
        let context = ContentPersonalRatingContext(
            groupId: nil, userGroupId: nil, selectedUser: member, members: [member],
            writeContext: MovieRatingWriteContext(groupId: nil, activationID: UUID())
        )
        for contribution in [
            Rating(reviewerId: member.id, reviewerName: member.name, scores: [:], comment: "Nur Text"),
            Rating(reviewerId: member.id, reviewerName: member.name, scores: [.action: 0])
        ] {
            let movie = Movie(title: "Ohne Zahl", year: "2026", ratings: [contribution])
            #expect(context.status(in: movie) == .submitted)
            #expect(make(movie, mode: mode) == nil)
        }
    }

    @Test func fazitOnlyContributionHasANumberOnlyInFazitMode() throws {
        let movie = Movie(title: "Fazit", year: "2026", ratings: [
            Rating(reviewerName: "Marc", scores: [:], fazitScore: 9)
        ])
        #expect(make(movie, mode: .ratingAverage) == nil)
        let result = try #require(make(movie, mode: .fazitAverage))
        #expect(result.value == 9)
        #expect(result.source == .groupFazit)
    }

    @Test(arguments: RatingDisplayMode.allCases)
    func textContributionCanShowTMDbWithoutChangingItsOwnership(mode: RatingDisplayMode) throws {
        let movie = Movie(title: "Text und TMDb", year: "2026", tmdbRating: 7.5, ratings: [
            Rating(reviewerName: "Marc", scores: [:], comment: "Nur ein Kommentar")
        ])
        let result = try #require(make(movie, mode: mode))
        #expect(result.value == 7.5)
        #expect(result.source == .tmdb)
        #expect(movie.ratings.count == 1)
        #expect(make(movie, mode: mode, showTMDb: false) == nil)
    }

    @Test func presentationCanBeBuiltOutsideTheMainActor() async {
        let movie = Movie(title: "Detached", year: "2026", ratings: [
            Rating(reviewerName: "Marc", scores: [.action: 3])
        ])
        let result = await Task.detached {
            ContentRatingValuePresentation.make(
                movie: movie, ratingDisplayMode: .fazitAverage,
                showRatings: true, showTMDbRatingsInLists: false
            )
        }.value
        #expect(result?.source == .groupCriteriaFallback)
        #expect(result?.value == 10)
    }

    private func make(
        _ movie: Movie, mode: RatingDisplayMode,
        showRatings: Bool = true, showTMDb: Bool = true
    ) -> ContentRatingValuePresentation? {
        ContentRatingValuePresentation.make(
            movie: movie, ratingDisplayMode: mode,
            showRatings: showRatings, showTMDbRatingsInLists: showTMDb
        )
    }
}
