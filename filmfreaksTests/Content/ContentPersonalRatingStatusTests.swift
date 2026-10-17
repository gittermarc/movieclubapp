import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ContentPersonalRatingStatusTests {
    @Test func stableReviewerIdentitySurvivesRenameAndNeverClaimsAForeignNamesake() {
        let selected = User(name: "Marc")
        let renamed = User(id: selected.id, name: "Neuer Name")
        let own = Rating(reviewerId: selected.id, reviewerName: "Marc", scores: [:])
        let foreign = Rating(reviewerId: UUID(), reviewerName: renamed.name, scores: [.music: 3])
        let context = makeContext(selected: selected, members: [renamed])

        #expect(context.status(in: makeMovie(ratings: [own, foreign])) == .submitted)
        #expect(context.status(in: makeMovie(ratings: [foreign])) == .missing)
    }

    @Test func everyExplicitContributionCountsEvenWithoutANumericAverage() {
        let member = User(name: "Marc")
        let context = makeContext(selected: member, members: [member])
        let contributions = [
            Rating(reviewerId: member.id, reviewerName: member.name, scores: [:]),
            Rating(reviewerName: "  MARC\n", scores: [:]),
            Rating(reviewerId: member.id, reviewerName: member.name, scores: [:], comment: "Nur Text"),
            Rating(reviewerId: member.id, reviewerName: member.name, scores: [:], fazitScore: 8),
            Rating(reviewerId: member.id, reviewerName: member.name, scores: [.action: 2])
        ]

        for contribution in contributions {
            #expect(context.status(in: makeMovie(ratings: [contribution])) == .submitted)
        }
    }

    @Test func ambiguousLegacyMembershipAndDuplicateContributionsRemainNeutral() {
        let member = User(name: "Marc")
        let namesake = User(name: "  MARC\n")
        let legacy = Rating(reviewerName: "Marc", scores: [:])
        let duplicate = Rating(reviewerName: "marc", scores: [:], comment: "Noch ein Beitrag")

        #expect(makeContext(selected: member, members: [member, namesake])
            .status(in: makeMovie(ratings: [legacy])) == .ambiguous)
        #expect(makeContext(selected: member, members: [member])
            .status(in: makeMovie(ratings: [legacy, duplicate])) == .ambiguous)
        #expect(makeContext(selected: member, members: [member])
            .status(in: makeMovie(ratings: [duplicate, legacy])) == .ambiguous)
    }

    @Test func onlyAKnownBaselineMayResolveAnUnknownHistoricalName() {
        let member = User(name: "Neuer Name")
        let legacy = Rating(reviewerName: "Historischer Name", scores: [:])
        let movie = makeMovie(ratings: [legacy])

        #expect(makeContext(selected: member, members: [member]).status(in: movie) == .missing)
        #expect(makeContext(selected: member, members: [member], baselineIDs: [movie.id: legacy.id])
            .status(in: movie) == .submitted)
        var foreign = movie
        foreign.ratings = [Rating(
            id: legacy.id, reviewerId: UUID(), reviewerName: member.name, scores: [:]
        )]
        #expect(makeContext(selected: member, members: [member], baselineIDs: [movie.id: legacy.id])
            .status(in: foreign) == .missing)
    }

    @Test func selectionMustBelongToCurrentMembersAndCurrentGroup() {
        let member = User(name: "Marc")
        let movie = makeMovie(ratings: [Rating(reviewerId: member.id, reviewerName: member.name, scores: [:])])
        let missingSelection = makeContext(selected: nil, members: [member])
        let removedSelection = makeContext(selected: member, members: [User(name: member.name)])
        let otherGroup = makeContext(selected: member, members: [member], userGroup: "other")
        let oldWriteGroup = makeContext(selected: member, members: [member], writeGroup: "other")

        for context in [missingSelection, removedSelection, otherGroup, oldWriteGroup, .unavailable] {
            #expect(!context.isAvailable)
            #expect(context.status(in: movie) == .unavailable)
        }
    }

    private func makeContext(
        selected: User?, members: [User], baselineIDs: [UUID: UUID] = [:],
        userGroup: String? = nil, writeGroup: String? = nil
    ) -> ContentPersonalRatingContext {
        ContentPersonalRatingContext(
            groupId: nil, userGroupId: userGroup, selectedUser: selected, members: members,
            writeContext: MovieRatingWriteContext(groupId: writeGroup, activationID: UUID()),
            baselineRatingIDs: baselineIDs
        )
    }

    private func makeMovie(ratings: [Rating]) -> Movie {
        Movie(title: "Arrival", year: "2016", ratings: ratings)
    }
}
