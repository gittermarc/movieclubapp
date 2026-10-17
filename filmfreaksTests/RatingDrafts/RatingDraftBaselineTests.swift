import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftBaselineTests {
    @Test func renameIdentityBackfillAndCloudMetadataDoNotCreateFalseConflict() {
        let original = Rating(reviewerName: "Marc", scores: [.action: 3], comment: "\nText\n", fazitScore: 8)
        var current = original
        current.id = UUID()
        current.reviewerId = UUID()
        current.reviewerName = "Umbenannt"
        current.updatedAt = Date(timeIntervalSince1970: 1_900_000_000)
        current.scores[.humor] = 0
        #expect(RatingDraftBaseline.matches(original, current))
        #expect(RatingDraftBaseline.matches(nil, nil))
    }

    @Test func changedSubmissionAndRemoteDeletionAreConflicts() {
        let original = Rating(reviewerId: UUID(), reviewerName: "Marc", scores: [.action: 1], comment: "Alt", fazitScore: 6)
        var criteria = original
        criteria.scores[.action] = 3
        var comment = original
        comment.comment = "Alt\n"
        var fazit = original
        fazit.fazitScore = 7
        var reviewer = original
        reviewer.reviewerId = UUID()
        for changed in [criteria, comment, fazit, reviewer] {
            #expect(!RatingDraftBaseline.matches(original, changed))
        }
        #expect(!RatingDraftBaseline.matches(original, nil))
        #expect(!RatingDraftBaseline.matches(nil, original))
    }

    @Test func nilAndEmptySavedCommentAreEquivalentWithoutTrimmingActualText() {
        let original = Rating(reviewerName: "Marc", scores: [:])
        var empty = original
        empty.comment = ""
        var whitespace = empty
        whitespace.comment = " "
        #expect(RatingDraftBaseline.matches(original, empty))
        #expect(!RatingDraftBaseline.matches(original, whitespace))
    }
}
