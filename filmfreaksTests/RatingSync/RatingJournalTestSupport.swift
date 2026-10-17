import Foundation
@testable import filmfreaks

@MainActor
enum RatingJournalTestFixtures {
    static let date = Date(timeIntervalSince1970: 1_800_000_000)

    static func upsert(
        groupId: String? = "group-a",
        movieId: UUID = UUID(),
        reviewerId: UUID = UUID(),
        comment: String = "Test",
        mutationID: UUID = UUID()
    ) throws -> RatingCloudMutation {
        try RatingMutationFactory.makeUpsert(
            rating: Rating(reviewerId: reviewerId, reviewerName: "Marc", scores: [.action: 3], comment: comment),
            movieId: movieId,
            groupId: groupId,
            now: date,
            mutationID: mutationID
        )
    }

    static func delete(for mutation: RatingCloudMutation) -> RatingCloudMutation {
        RatingMutationFactory.makeDelete(
            movieId: mutation.key.movieId,
            groupId: mutation.key.groupId,
            reviewerId: mutation.key.reviewerId,
            now: date
        )
    }

    static func writePayload(
        entries: [RatingJournalEntry],
        groupId: String?,
        version: Int = 1,
        to url: URL
    ) throws {
        let data = try JSONEncoder().encode(TestPayload(version: version, groupId: groupId, entries: entries))
        try FoundationRatingJournalFileSystem().writeAtomically(data, to: url)
    }

    private nonisolated struct TestPayload: Codable {
        let version: Int
        let groupId: String?
        let entries: [RatingJournalEntry]
    }
}

@MainActor
final class FailingRatingJournalFileSystem: RatingJournalFileSystem {
    enum Failure: Error { case injected }
    var failReads = false
    var failWrites = false
    var failExistence = false
    private let base = FoundationRatingJournalFileSystem()

    func fileExists(at url: URL) throws -> Bool {
        if failExistence { throw Failure.injected }
        return try base.fileExists(at: url)
    }

    func read(at url: URL) throws -> Data {
        if failReads { throw Failure.injected }
        return try base.read(at: url)
    }

    func writeAtomically(_ data: Data, to url: URL) throws {
        if failWrites { throw Failure.injected }
        try base.writeAtomically(data, to: url)
    }
}
