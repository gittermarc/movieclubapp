internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingAccessibilityTests {
    @Test func spokenCriteriaRetainTheirNameActualValueAndContributionCount() {
        for criterion in RatingCriterion.allCases {
            let value = "2,3 von 3"
            let label = MovieRatingAccessibility.criterionLabel(name: criterion.rawValue, value: value, count: 12)
            #expect(label.contains(criterion.rawValue))
            #expect(label.contains(value))
            #expect(label.contains("12 Beiträge"))
        }
        let metric = MovieRatingAccessibility.metricLabel(title: "Kriterien Ø", value: "7,8 / 10", count: 2)
        #expect(metric.contains("Kriterienmittel") && metric.contains("7,8 von 10") && metric.contains("2 Wertungen"))
    }

    @Test(arguments: [280.0, 1_024.0])
    func textContributionKeepsReviewAndAllMissingCriteriaAvailableAtLargestType(width: Double) throws {
        let rating = RatingQualityLayoutSupport.rating(textOnly: true)
        let summary = MovieRatingGroupSummary(ratings: [rating])
        #expect(summary.ratingsCount == 1)
        #expect(summary.averageRating == nil && summary.averageFazit == nil)
        #expect(MovieRatingReviewPresentation.comment(for: rating) == rating.comment)
        for criterion in RatingCriterion.allCases {
            let label = MovieRatingAccessibility.criterionLabel(name: criterion.rawValue, value: "Nicht bewertet")
            #expect(label.contains(criterion.rawValue) && label.contains("Nicht bewertet"))
            #expect(label.contains("0/3") == false)
        }
        let content = VStack {
            MovieRatingsGroupSummaryCard(summary: summary, tintColor: .blue)
            RatingQualityMemberHost(rating: rating)
        }
        let size = try RatingQualityLayoutSupport.measure(content, width: width, size: .accessibility5)
        #expect(size.height > 0 && size.height.isFinite && size.width <= width + 0.5)

        let reader = MovieRatingReviewReaderView(
            movie: Movie(title: "Ein Film mit einer vollständigen Rezension", year: "2026", ratings: [rating]),
            rating: rating, comment: rating.comment!, member: nil, groupId: nil,
            isCurrentUser: true, tintColor: .blue
        )
        let readerSize = try RatingQualityLayoutSupport.measure(reader, width: width, size: .accessibility5)
        #expect(readerSize.height > 0 && readerSize.height.isFinite && readerSize.width <= width + 0.5)
    }
}
