import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct TimelineCardAccessibilityTests {
    @Test func accessibleProjectionContainsTheCompleteVisibleTitleYearDateAndLocation() {
        let movie = TimelineQualityTestSupport.movie(longText: true)
        let projection = TimelineQualityTestSupport.presentation(movie)
        #expect(projection.title == movie.title)
        #expect(projection.year == movie.year)
        #expect(projection.locationText == movie.watchedLocation)
        for visibleText in [projection.title, projection.year, projection.watchedDateText,
                            projection.locationText!, projection.ratingText!] {
            #expect(projection.accessibilityLabel.contains(visibleText))
        }
        #expect(movie.watchedDate != nil)
    }

    @Test func unknownDateAndAbsentLocationDoNotInventMetadata() {
        var movie = TimelineQualityTestSupport.movie(dated: false)
        movie.watchedLocation = " \n\t "
        let original = movie
        let projection = TimelineQualityTestSupport.presentation(movie, showRatings: false)
        #expect(projection.watchedDateText == "Datum unbekannt")
        #expect(projection.accessibilityLabel.contains("Datum unbekannt"))
        #expect(projection.locationText == nil)
        #expect(projection.ratingText == nil)
        #expect(movie == original && movie.watchedDate == nil)

        movie.watchedLocation = nil
        let missingLocation = TimelineQualityTestSupport.presentation(movie)
        #expect(missingLocation.locationText == nil)
        #expect(!missingLocation.accessibilityLabel.contains("Germering"))

        movie.watchedLocation = "  Germering  "
        #expect(TimelineQualityTestSupport.presentation(movie).locationText == "  Germering  ")
    }

    @Test(arguments: [RatingDisplayMode.ratingAverage, .fazitAverage])
    func hiddenRatingsAndDisabledTMDbFallbackNeverLeakIntoTheSpokenProjection(mode: RatingDisplayMode) throws {
        let unrated = TimelineQualityTestSupport.movie()
        let shown = TimelineQualityTestSupport.presentation(unrated, mode: mode)
        let number = try #require(shown.ratingText)
        #expect(shown.accessibilityLabel.contains(number))

        let hidden = TimelineQualityTestSupport.presentation(unrated, showRatings: false, mode: mode)
        let fallbackDisabled = TimelineQualityTestSupport.presentation(unrated, showTMDb: false, mode: mode)
        #expect(hidden.ratingText == nil && !hidden.accessibilityLabel.contains(number))
        #expect(fallbackDisabled.ratingText == nil && !fallbackDisabled.accessibilityLabel.contains(number))
        #expect(!hidden.accessibilityLabel.contains("TMDb"))
        #expect(!fallbackDisabled.accessibilityLabel.contains("TMDb"))
    }

    @Test func eachRatingModeUsesTheExistingGroupCalculationAndTextContributionsStayUnrated() throws {
        var movie = TimelineQualityTestSupport.movie()
        movie.ratings = [Rating(reviewerName: "Alex", scores: [.action: 1, .music: 2], fazitScore: 9)]
        let criteria = TimelineQualityTestSupport.presentation(movie, showTMDb: false, mode: .ratingAverage)
        let conclusion = TimelineQualityTestSupport.presentation(movie, showTMDb: false, mode: .fazitAverage)
        #expect(movie.groupAverage(for: .ratingAverage) == 5)
        #expect(movie.groupAverage(for: .fazitAverage) == 9)
        #expect(try #require(criteria.ratingText).contains("5"))
        #expect(try #require(conclusion.ratingText).contains("9"))
        #expect(criteria.ratingText != conclusion.ratingText)
        #expect(criteria.accessibilityLabel.contains(criteria.ratingText!))
        #expect(conclusion.accessibilityLabel.contains(conclusion.ratingText!))

        movie.ratings = [Rating(reviewerName: "Alex", scores: [:], comment: "Ein vollständiger Textbeitrag")]
        #expect(TimelineQualityTestSupport.presentation(movie, showTMDb: false).ratingText == nil)
        #expect(TimelineQualityTestSupport.presentation(movie, showTMDb: true).ratingText != nil)
        #expect(movie.ratings.count == 1)
    }
}
