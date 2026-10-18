import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ClubHomeActivityAvatarTests {
    private let fixture = ClubHomeTestFixture()

    @Test func currentIdsSurviveRenamesButHistoricalIdsCannotAdoptANamesakeAvatar() {
        let renamed = User(id: fixture.member.id, name: "Neuer Name", avatarVersion: "v2")
        let context = fixture.context(selected: renamed, members: [renamed])
        let known = presentation(actorID: renamed.id, name: "Früherer Name", context: context)
        #expect(known.member == renamed)
        #expect(known.actorName == "Früherer Name")
        let historic = presentation(actorID: fixture.uuid(99), name: renamed.name, context: context)
        #expect(historic.member == nil)
        #expect(historic.actorName == renamed.name)
    }

    @Test func legacyNamesUseOnlyExistingUniqueResolutionAndMismatchingGroupsAreNeutral() {
        let context = fixture.context()
        #expect(presentation(actorID: nil, name: "  MARC  ", context: context).member == fixture.member)
        let namesakes = fixture.context(members: [fixture.member, User(name: fixture.member.name)])
        #expect(presentation(actorID: nil, name: "Marc", context: namesakes).member == nil)
        #expect(presentation(actorID: fixture.member.id, name: "Marc", context: fixture.context(userGroup: "other"))
            .member == nil)
        #expect(presentation(actorID: nil, name: " ", context: context).actorName == "Jemand")
        // Rating callers retain their existing public resolver and behavior.
        #expect(MemberAvatarResolver.member(memberId: nil, name: "Marc", in: [fixture.member]) == fixture.member)
    }

    private func presentation(actorID: UUID?, name: String, context: ClubHomeContext) -> ClubHomeActivityPresentation {
        ClubHomeActivityPresentation(event: UnifiedGroupActivityEvent(movieEvent: GroupActivityEvent(
            kind: .movieAdded, date: fixture.now, actorName: name, actorId: actorID, movieId: fixture.uuid(1),
            movieTitle: "Film", movieYear: "2026", posterPath: nil, ratingValue: nil)), context: context)
    }
}
