import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingMutationFactoryTests {
    private let date = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func legacyIdentityIsDeterministicWithinGroupIncludingDefaultContext() throws {
        let movieId = UUID()
        let rating = Rating(reviewerName: " Marc ", scores: [:], comment: "Nur Text")
        let first = try RatingMutationFactory.makeUpsert(rating: rating, movieId: movieId, groupId: "group-a", now: date)
        let second = try RatingMutationFactory.makeUpsert(rating: rating, movieId: movieId, groupId: "group-a", now: date)
        let other = try RatingMutationFactory.makeUpsert(rating: rating, movieId: movieId, groupId: "group-b", now: date)
        let local = try RatingMutationFactory.makeUpsert(rating: rating, movieId: movieId, groupId: nil, now: date)
        let localAgain = try RatingMutationFactory.makeUpsert(rating: rating, movieId: movieId, groupId: "  ", now: date)

        #expect(first.key.reviewerId == second.key.reviewerId)
        #expect(first.key.reviewerId != other.key.reviewerId)
        #expect(local.key.reviewerId == localAgain.key.reviewerId)
        #expect(local.key.reviewerId == StableID.deterministicUUID(forName: "Marc", groupId: "__default__"))
        #expect(local.key.groupId == nil)
        #expect(first.rating?.id == rating.id)
        #expect(first.rating?.comment == rating.comment)
        #expect(first.rating?.reviewerName == rating.reviewerName)
    }

    @Test func existingIdentityAndTimestampSurviveNameChangeAndPreparation() throws {
        let reviewerId = UUID()
        let timestamp = date.addingTimeInterval(-120)
        let rating = Rating(reviewerId: reviewerId, reviewerName: "Neuer Name", scores: [.action: 0], updatedAt: timestamp)
        let mutationID = UUID()
        let mutation = try RatingMutationFactory.makeUpsert(
            rating: rating, movieId: UUID(), groupId: " group-a ", now: date, mutationID: mutationID
        )

        #expect(mutation.id == mutationID)
        #expect(mutation.key.groupId == "group-a")
        #expect(mutation.key.reviewerId == reviewerId)
        #expect(mutation.rating == rating)
    }

    @Test func missingTimestampIsAddedOnceWithoutChangingRatingPayload() throws {
        let rating = Rating(reviewerName: "Marc", scores: [.music: 2], comment: "Bewertung", fazitScore: 8)
        let first = try RatingMutationFactory.makeUpsert(rating: rating, movieId: UUID(), groupId: nil, now: date)
        let prepared = try #require(first.rating)
        let second = try RatingMutationFactory.makeUpsert(
            rating: prepared, movieId: first.key.movieId, groupId: nil, now: date.addingTimeInterval(300)
        )

        #expect(prepared.updatedAt == date)
        #expect(second.rating == prepared)
        #expect(prepared.scores == rating.scores)
        #expect(prepared.fazitScore == rating.fazitScore)
    }

    @Test func blankLegacyNameWithoutIdentityIsRejected() {
        #expect(throws: RatingMutationValidationError.missingReviewerIdentity) {
            try RatingMutationFactory.makeUpsert(
                rating: Rating(reviewerName: " \n ", scores: [:]), movieId: UUID(), groupId: nil, now: date
            )
        }
    }

    @Test func blankDisplayNameWithExistingIdentityIsPreserved() throws {
        let reviewerId = UUID()
        let mutation = try RatingMutationFactory.makeUpsert(
            rating: Rating(reviewerId: reviewerId, reviewerName: "", scores: [:]),
            movieId: UUID(), groupId: nil, now: date
        )
        #expect(mutation.key.reviewerId == reviewerId)
        #expect(mutation.rating?.reviewerName == "")
    }

    @Test func deleteCarriesStableIdentityWithoutPayload() throws {
        let reviewerId = UUID()
        let movieId = UUID()
        let mutationID = UUID()
        let mutation = RatingMutationFactory.makeDelete(
            movieId: movieId, groupId: " group-a ", reviewerId: reviewerId, now: date, mutationID: mutationID
        )

        try mutation.validate()
        #expect(mutation.id == mutationID)
        #expect(mutation.key == RatingMutationKey(groupId: "group-a", movieId: movieId, reviewerId: reviewerId))
        #expect(mutation.operation == .delete)
        #expect(mutation.rating == nil)
    }

    @Test func keyCodableNormalizesEmptyGroupsAndRetainsReviewer() throws {
        let key = RatingMutationKey(groupId: " \n", movieId: UUID(), reviewerId: UUID())
        let roundTrip = try JSONDecoder().decode(RatingMutationKey.self, from: JSONEncoder().encode(key))
        #expect(roundTrip == key)
        #expect(roundTrip.groupId == nil)
    }

    @Test func mutationValidationRejectsMismatchedReviewerAndMissingTimestamp() throws {
        let key = RatingMutationKey(groupId: nil, movieId: UUID(), reviewerId: UUID())
        let mismatched = RatingCloudMutation(
            id: UUID(), key: key, operation: .upsert,
            rating: Rating(reviewerId: UUID(), reviewerName: "Marc", scores: [:], updatedAt: date),
            createdAt: date
        )
        #expect(throws: RatingMutationValidationError.reviewerIdentityMismatch) { try mismatched.validate() }
        let missingTimestamp = RatingCloudMutation(
            id: UUID(), key: key, operation: .upsert,
            rating: Rating(reviewerId: key.reviewerId, reviewerName: "Marc", scores: [:]), createdAt: date
        )
        #expect(throws: RatingMutationValidationError.missingPayloadTimestamp) { try missingTimestamp.validate() }
    }

    @Test func mutationValidationRejectsPayloadOnDeletionAndNonFiniteDate() throws {
        let key = RatingMutationKey(groupId: nil, movieId: UUID(), reviewerId: UUID())
        let invalidDelete = RatingCloudMutation(
            id: UUID(), key: key, operation: .delete,
            rating: Rating(reviewerId: key.reviewerId, reviewerName: "Marc", scores: [:], updatedAt: date),
            createdAt: date
        )
        #expect(throws: RatingMutationValidationError.unexpectedDeletePayload) { try invalidDelete.validate() }
        let invalidDate = RatingCloudMutation(
            id: UUID(), key: key, operation: .delete, rating: nil,
            createdAt: Date(timeIntervalSinceReferenceDate: .infinity)
        )
        #expect(throws: RatingMutationValidationError.invalidTimestamp) { try invalidDate.validate() }
    }
}
