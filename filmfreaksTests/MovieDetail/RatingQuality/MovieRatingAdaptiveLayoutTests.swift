internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingAdaptiveLayoutTests {
    @Test func allSevenCriteriaUseOneRowEachWhenNarrowOrAtAccessibilitySizes() throws {
        let content = MovieRatingAdaptiveGrid {
            ForEach(RatingCriterion.allCases) { _ in
                Color.clear.frame(height: 24)
            }
        }
        // Seven actual Layout subviews: narrow = 7 rows; regular iPad = 4 rows.
        let narrow = try RatingQualityLayoutSupport.measure(content, width: 280)
        let wide = try RatingQualityLayoutSupport.measure(content, width: 1_024)
        let accessible = try RatingQualityLayoutSupport.measure(content, width: 1_024, size: .accessibility5)
        #expect(abs(narrow.height - (7 * 24 + 6 * 8)) < 1)
        #expect(abs(wide.height - (4 * 24 + 3 * 8)) < 1)
        #expect(abs(accessible.height - narrow.height) < 1)
        #expect(narrow.width <= 280.5 && wide.width <= 1_024.5)
    }

    @Test(arguments: [280.0, 320.0, 768.0, 1_024.0])
    func completeSummaryAndProfileGrowAtLargestTypeWithoutWideningTheWindow(width: Double) throws {
        let rating = RatingQualityLayoutSupport.rating()
        let summary = MovieRatingsGroupSummaryCard(summary: MovieRatingGroupSummary(ratings: [rating]), tintColor: .blue)
        let profile = MovieRatingCriteriaProfileView(rating: rating, tintColor: .blue)
        let ordinary = try RatingQualityLayoutSupport.measure(summary, width: width)
        let accessible = try RatingQualityLayoutSupport.measure(summary, width: width, size: .accessibility5)
        let ordinaryProfile = try RatingQualityLayoutSupport.measure(profile, width: width)
        let accessibleProfile = try RatingQualityLayoutSupport.measure(profile, width: width, size: .accessibility5)
        #expect(ordinary.height > 0 && ordinary.height.isFinite)
        #expect(accessible.height.isFinite && accessible.height > ordinary.height)
        #expect(accessibleProfile.height.isFinite && accessibleProfile.height > ordinaryProfile.height)
        #expect(accessible.width <= width + 0.5 && accessibleProfile.width <= width + 0.5)
    }

    @Test func memberNameAndCurrentUserMarkerHaveNaturalHeightInsteadOfTruncating() throws {
        let brief = RatingQualityMemberHost(rating: RatingQualityLayoutSupport.rating(name: "Alex"))
        let long = RatingQualityMemberHost(rating: RatingQualityLayoutSupport.rating())
        let briefSize = try RatingQualityLayoutSupport.measure(brief, width: 280)
        let longSize = try RatingQualityLayoutSupport.measure(long, width: 280)
        let largest = try RatingQualityLayoutSupport.measure(long, width: 280, size: .accessibility5)
        #expect(longSize.height > briefSize.height)
        #expect(largest.height.isFinite && largest.height > longSize.height)
        #expect(longSize.width <= 280.5 && largest.width <= 280.5)
    }

    @Test func opaqueHighContrastCardsKeepTheSameInformationAndGeometry() throws {
        let rating = RatingQualityLayoutSupport.rating()
        let content = VStack {
            MovieRatingsGroupSummaryCard(summary: MovieRatingGroupSummary(ratings: [rating]), tintColor: .blue)
            RatingQualityMemberHost(rating: rating)
        }
        let ordinary = try RatingQualityLayoutSupport.measure(content, width: 320, size: .accessibility5)
        let adapted = try RatingQualityLayoutSupport.measure(content, width: 320, size: .accessibility5, opaque: true)
        #expect(abs(ordinary.height - adapted.height) < 1)
        #expect(abs(ordinary.width - adapted.width) < 1)
    }
}
