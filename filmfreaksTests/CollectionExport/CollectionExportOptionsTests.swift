#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

struct CollectionExportOptionsTests {
    @Test func aFreshSelectionDoesNotRetainPriorPermissions() throws {
        var previous = CollectionExportOptions()
        previous.setRatings(.all)
        previous.decideBacklog(.include)
        previous.setReviewerNames(true)
        previous.setComments(true)
        previous.setLocations(true)
        let full = try previous.resolved()
        #expect(full == CollectionExportSelection(movies: .both, ratings: .all, backlogRatings: true,
                                                   reviewerNames: true, comments: true, locations: true))
        let initial = try CollectionExportOptions().resolved()
        #expect(initial == CollectionExportSelection(movies: .both, ratings: .none, backlogRatings: false,
                                                      reviewerNames: false, comments: false, locations: false))
    }

    @Test func invalidatedGrantsDoNotReturnWhenAFormerScopeIsSelectedAgain() throws {
        var options = CollectionExportOptions(ratings: .mine, backlogDecision: .include,
                                              reviewerNames: true, comments: true, locations: true)
        options.setRatings(.all)
        #expect(options.needsBacklogDecision)
        #expect(!options.reviewerNames)
        #expect(!options.comments)
        #expect(options.locations)
        options.decideBacklog(.include)
        options.setMovies(.watched)
        options.decideBacklog(.include)
        let seen = try options.resolved()
        #expect(!seen.backlogRatings)
        options.setMovies(.both)
        #expect(options.needsBacklogDecision)
        options.decideBacklog(.exclude)
        #expect(options.excludedBacklogRatings)
        #expect(!options.reducedToFilmsOnly)
        options.setMovies(.backlog)
        #expect(options.needsBacklogDecision)
        options.setLocations(true)
        #expect(!options.locations)
        options.setMovies(.both)
        #expect(!options.locations)
        options.setReviewerNames(true)
        options.setComments(true)
        options.setRatings(.none)
        options.setReviewerNames(true)
        options.setComments(true)
        options.decideBacklog(.include)
        let onlyFilms = try options.resolved()
        #expect(!onlyFilms.reviewerNames)
        #expect(!onlyFilms.comments)
        #expect(!onlyFilms.backlogRatings)
        options.setRatings(.mine)
        #expect(options.needsBacklogDecision)
        #expect(!options.comments)
        #expect(!options.reviewerNames)
    }

    @Test func excludingRatingsFromBacklogAloneChangesTheVisibleScope() throws {
        var options = CollectionExportOptions(movies: .backlog, ratings: .all, reviewerNames: true, comments: true)
        #expect(options.needsBacklogDecision)
        options.decideBacklog(.exclude)
        #expect(options.ratings == .none)
        #expect(options.excludedBacklogRatings)
        #expect(options.reducedToFilmsOnly)
        let selection = try options.resolved()
        #expect(selection == CollectionExportSelection(movies: .backlog, ratings: .none, backlogRatings: false,
                                                        reviewerNames: false, comments: false, locations: false))
        options.setRatings(.all)
        #expect(options.needsBacklogDecision)
        #expect(!options.reducedToFilmsOnly)
        options.decideBacklog(.include)
        #expect(!options.needsBacklogDecision)
        options.decideBacklog(.undecided)
        #expect(options.needsBacklogDecision)
    }

    @Test(arguments: [CollectionExportMovies.both, .watched, .backlog],
          [CollectionExportRatings.none, .mine, .all])
    func everyDecisionAndEveryFieldCombination(movies: CollectionExportMovies, ratings: CollectionExportRatings) throws {
        for decision in CollectionExportBacklogDecision.allCases {
            for mask in 0..<8 {
                let names = mask & 1 != 0
                let comments = mask & 2 != 0
                let locations = mask & 4 != 0
                let options = CollectionExportOptions(
                    movies: movies, ratings: ratings, backlogDecision: decision,
                    reviewerNames: names, comments: comments, locations: locations
                )
                let asks = movies != .watched && ratings != .none
                if asks && decision == .undecided {
                    do {
                        _ = try options.resolved()
                        Issue.record("A missing decision must block the request.")
                    } catch CollectionExportProjectionError.backlogDecisionRequired {
                        #expect(options.needsBacklogDecision)
                    }
                    continue
                }
                let actual = try options.resolved()
                let onlyFilms = ratings == .none || (movies == .backlog && decision == .exclude)
                let expected = CollectionExportSelection(
                    movies: movies, ratings: onlyFilms ? .none : ratings, backlogRatings: asks && decision == .include,
                    reviewerNames: names && !onlyFilms, comments: comments && !onlyFilms,
                    locations: locations && movies != .backlog
                )
                #expect(actual == expected)
                #expect(options.excludedBacklogRatings == (asks && decision == .exclude))
            }
        }
    }
}
#endif
