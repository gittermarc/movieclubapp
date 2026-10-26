import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ClubHomePersonalRatingTests {
    private let fixture = ClubHomeTestFixture()

    @Test func persistedTextAndFazitContributionsAreSubmittedWithoutNumericCriteria() {
        let text = Rating(
            reviewerId: fixture.member.id, reviewerName: fixture.member.name,
            scores: [:], comment: "Ein gespeicherter Text"
        )
        let fazit = Rating(
            reviewerId: fixture.member.id, reviewerName: fixture.member.name, scores: [:], fazitScore: 8
        )
        let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: [
            fixture.movie(1, ratings: [text]), fixture.movie(2, ratings: [fazit]), fixture.movie(3)
        ]))

        #expect(snapshot.missingRatingCount == 1)
        #expect(snapshot.missingRatingPreview.map(\.id) == [fixture.uuid(3)])
    }

    @Test func ambiguousLegacyContributionsAreNeutralAndNeverClaimedAsMissing() {
        let legacy = Rating(reviewerName: fixture.member.name, scores: [:], comment: "Legacy")
        let duplicate = Rating(reviewerName: fixture.member.name, scores: [:])
        let duplicateMovie = fixture.movie(1, ratings: [legacy, duplicate])
        let namesakeContext = fixture.context(members: [fixture.member, User(name: fixture.member.name)])
        let namesakeMovie = fixture.movie(2, ratings: [legacy])

        #expect(ClubHomeSnapshotBuilder.build(input: fixture.input(movies: [duplicateMovie]))
            .missingRatingCount == 0)
        #expect(ClubHomeSnapshotBuilder.build(input: fixture.input(
            movies: [namesakeMovie], context: namesakeContext
        )).missingRatingCount == 0)
    }

    @Test func invalidProfilesAndDifferentActivationsKeepPersonalCountsUnavailable() {
        let movie = fixture.movie(1)
        let contexts = [
            fixture.context(members: []), fixture.context(userGroup: "other"),
            fixture.context(personalWriteContext: MovieRatingWriteContext(groupId: "club", activationID: UUID())),
            ClubHomeContext(
                writeContext: fixture.activation,
                personalRatingContext: ContentPersonalRatingContext(
                    groupId: "club", userGroupId: "club", selectedUser: nil,
                    members: [fixture.member], writeContext: fixture.activation
                )
            )
        ]
        for context in contexts {
            let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: [movie], context: context))
            #expect(snapshot.missingRatingCount == 0)
            #expect(snapshot.missingRatingPreview.isEmpty)
        }
    }

    @Test func missingPreviewUsesWatchDateThenTitleThenUUIDAndCapsAtThree() {
        let older = fixture.now.addingTimeInterval(-86_400)
        let latest = fixture.now
        let movies = [
            fixture.movie(6, title: "Ohne Datum"), fixture.movie(5, title: "Alt", watched: older),
            fixture.movie(3, title: "Beta", watched: latest),
            fixture.movie(2, title: "Alpha", watched: latest),
            fixture.movie(1, title: "Alpha", watched: latest)
        ]
        let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: movies))

        #expect(snapshot.missingRatingCount == 5)
        #expect(snapshot.missingRatingPreview.map(\.id) == [fixture.uuid(1), fixture.uuid(2), fixture.uuid(3)])
        let withoutDated = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: [movies[0], movies[1]]))
        #expect(withoutDated.missingRatingPreview.map(\.id) == [fixture.uuid(5), fixture.uuid(6)])
    }

    @Test func onlyProjectedPersistedContributionsMatterForOfflineUpsertsAndDeletes() {
        var movie = fixture.movie(1)
        let initial = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: [movie]))
        movie.ratings = [Rating(
            reviewerId: fixture.member.id, reviewerName: fixture.member.name,
            scores: [:], comment: "Lokal dauerhaft angenommen; noch offline"
        )]
        let upsert = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: [movie]))
        movie.ratings = []
        let delete = ClubHomeSnapshotBuilder.build(input: fixture.input(movies: [movie]))

        #expect(initial.missingRatingCount == 1)
        #expect(upsert.missingRatingCount == 0)
        #expect(delete.missingRatingCount == 1)
        // No draft input exists: unsaved text never enters this projection.
        #expect(movie.ratings.isEmpty)
    }

    @Test func baselineOwnershipUsesTheSharedResolver() {
        let legacy = Rating(reviewerName: "Früherer Name", scores: [:], comment: "Gespeichert")
        let movie = fixture.movie(1, ratings: [legacy])
        let context = fixture.context(baselineIDs: [movie.id: legacy.id])

        #expect(ClubHomeSnapshotBuilder.build(input: fixture.input(movies: [movie], context: context))
            .missingRatingCount == 0)
    }
}
