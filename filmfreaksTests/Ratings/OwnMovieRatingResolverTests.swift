import Foundation
import Testing
@testable import filmfreaks

struct OwnMovieRatingResolverTests {
    @Test func stableReviewerIDWinsOverNamesEvenWhenMemberNamesAreAmbiguous() {
        let member = User(name: "Marc")
        let otherMember = User(name: "Marc")
        let own = Rating(reviewerId: member.id, reviewerName: "Alter Name", scores: [:], comment: "Mein Text")
        let legacy = Rating(reviewerName: "Marc", scores: [.action: 1])
        let other = Rating(reviewerId: otherMember.id, reviewerName: "Marc", scores: [.action: 3])

        let resolved = OwnMovieRatingResolver.rating(
            in: [other, legacy, own], selectedUser: member, members: [member, otherMember],
            baselineRatingID: legacy.id
        )

        #expect(resolved == own)
    }

    @Test func uniqueLegacyTextAndFazitContributionsCountAsExistingContributions() {
        let member = User(name: "Marc")
        let text = Rating(reviewerName: "  MARC\n", scores: [:], comment: "Nur eine Rezension.")
        let fazit = Rating(reviewerName: "Marc", scores: [:], fazitScore: 8)

        #expect(OwnMovieRatingResolver.rating(in: [text], selectedUser: member, members: [member]) == text)
        #expect(OwnMovieRatingResolver.rating(in: [fazit], selectedUser: member, members: [member]) == fazit)
    }

    @Test func duplicateMemberNamesDoNotClaimOneLegacyContribution() {
        let member = User(name: "Marc")
        let namesake = User(name: "  mArC\n")
        let legacy = Rating(reviewerName: "Marc", scores: [.action: 3])

        #expect(OwnMovieRatingResolver.rating(
            in: [legacy], selectedUser: member, members: [member, namesake]
        ) == nil)
        #expect(OwnMovieRatingResolver.rating(
            in: [legacy], selectedUser: namesake, members: [member, namesake]
        ) == nil)
    }

    @Test func duplicateLegacyContributionsAreNotResolvedByArrayOrder() {
        let member = User(name: "Marc")
        let first = Rating(reviewerName: "Marc", scores: [.action: 3])
        let second = Rating(reviewerName: "MARC", scores: [:], comment: "Zweiter Beitrag")

        #expect(OwnMovieRatingResolver.rating(
            in: [first, second], selectedUser: member, members: [member]
        ) == nil)
        #expect(OwnMovieRatingResolver.rating(
            in: [second, first], selectedUser: member, members: [member]
        ) == nil)
    }

    @Test func aKnownOtherReviewerIsNeverClaimedByNameOrRememberedRatingID() {
        let member = User(name: "Marc")
        let other = Rating(reviewerId: UUID(), reviewerName: "Marc", scores: [.music: 3])

        #expect(OwnMovieRatingResolver.rating(
            in: [other], selectedUser: member, members: [member], baselineRatingID: other.id
        ) == nil)
    }

    @Test func rememberedLegacyBaselineSurvivesRenameAndNeverChangesItsRatingID() {
        let member = User(name: "Neuer Name")
        let legacy = Rating(reviewerName: "Bisheriger Name", scores: [:], comment: "Bestehender Beitrag")
        let namesake = User(name: member.name)

        let resolved = OwnMovieRatingResolver.rating(
            in: [legacy], selectedUser: member, members: [member, namesake],
            baselineRatingID: legacy.id
        )

        #expect(resolved == legacy)
        #expect(resolved?.id == legacy.id)
        #expect(resolved?.reviewerId == nil)
    }

    @Test func staleSelectionUsesTheCurrentMemberNameAndRemovedSelectionIsAbsent() {
        let selected = User(name: "Bisheriger Name")
        let renamed = User(id: selected.id, name: "Neuer Name")
        let currentLegacy = Rating(reviewerName: renamed.name, scores: [:], fazitScore: 9)
        let oldLegacy = Rating(reviewerName: selected.name, scores: [.music: 3])

        #expect(OwnMovieRatingResolver.rating(
            in: [oldLegacy, currentLegacy], selectedUser: selected, members: [renamed]
        ) == currentLegacy)
        #expect(OwnMovieRatingResolver.rating(
            in: [currentLegacy], selectedUser: selected, members: [User(name: selected.name)]
        ) == nil)
        #expect(OwnMovieRatingResolver.rating(
            in: [currentLegacy], selectedUser: nil, members: [renamed]
        ) == nil)
    }

    @Test func ownHighlightAndOrderingUseTheSameUnambiguousResolution() {
        let member = User(name: "Marc")
        let namesake = User(name: "Marc")
        let legacy = Rating(reviewerName: "Marc", scores: [:], comment: "Unklare Zuordnung")
        let anna = Rating(reviewerName: "Anna", scores: [.music: 2])
        let ratings = [legacy, anna]

        #expect(!MovieRatingPresentation.belongsToCurrentUser(
            legacy, selectedUserID: member.id, selectedUserName: member.name,
            ratings: ratings, members: [member, namesake]
        ))
        let ordered = MovieRatingPresentation.orderedRatings(
            ratings, selectedUserID: member.id, selectedUserName: member.name,
            members: [member, namesake]
        )
        #expect(ordered.map(\.id) == [anna.id, legacy.id])
    }
}
