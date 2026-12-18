import Foundation
import Testing
@testable import filmfreaks

struct MovieNightRecommendationTests {
    private typealias E = MovieNightRecommendationExample
    private typealias Club = MovieTasteClubFixture

    @Test func onlyTheAcceptedAudienceReversesTheClubOrder() throws {
        let input = E.input([E.response(Club.frequent), E.response(Club.quiet),
                             E.response(Club.generous, .declined)])
        let source = try #require(input.source)
        let rows = input.candidates.map { ContentMovieItem(movie: $0) }
        let club = MovieBacklogRanking.make(source: source, backlog: input.backlog, watched: input.watched,
                                            ordered: rows)
        // Per genre the deviations ±4 become ±1/9. A has two supporters
        // and one opponent. The mean 1/27 times 3/4 times 1/2 is 1/72.
        let a = try #require(club.items.first?.clubMatch)
        #expect(abs(a.score - 1.0 / 72) < 1e-12)
        #expect(club.items.map(\.id) == [Club.id(21), Club.id(22)])
        let result = input.calculate()
        #expect(result.acceptedCount == 2)
        #expect(result.coverage == 1)
        #expect(result.hasEvidence)
        #expect(result.orderedIDs == [Club.id(22), Club.id(21)])
        #expect(result.reasons[Club.id(21)] == nil)
        let reason = try #require(result.reasons[Club.id(22)])
        #expect(reason.contains("Drama"))
        #expect(!reason.contains(Club.frequent.name))
        #expect(!reason.contains("9"))
        // Lea's vote alone gives B (+1/9) × 1/2. Noa is not a second vote.
        let taste = MovieTasteCalculator.calculate(source.input(), for: .subset([Club.frequent.id, Club.quiet.id]))
        let b = MovieBacklogRanking.make(groupID: Club.group, backlog: input.backlog, watched: input.watched,
                                          ordered: rows, profile: taste)
        let points = try #require(b.items.first?.clubMatch?.score)
        #expect(abs(points - 1.0 / 18) < 1e-12)
        let alone = E.input([E.response(Club.frequent)]).calculate()
        #expect(alone.acceptedCount == 1)
        #expect(alone.orderedIDs == result.orderedIDs)
        #expect(alone.reasons == result.reasons)
    }

    @Test func noAcceptancesOrEvidenceNeverBorrowTheClubProfile() {
        let unconfirmed = E.input([E.response(Club.frequent, .pending), E.response(Club.strict, .declined)])
        #expect(unconfirmed.acceptedMemberIDs.isEmpty)
        let silent = E.input([E.response(Club.quiet)]).calculate()
        #expect(silent.acceptedCount == 1)
        #expect(silent.coverage == 0)
        let divided = E.input([E.response(Club.generous), E.response(Club.frequent)]).calculate()
        #expect(divided.coverage == 2)
        #expect(divided.reasons[Club.id(21)]?.contains("auseinander") == true)
        for result in [unconfirmed.calculate(), E.input([]).calculate(), silent, divided] {
            #expect(!result.hasEvidence)
            #expect(result.orderedIDs == [Club.id(21), Club.id(22)])
        }
    }

    @Test func identityIsResolvedBeforeNarrowingTheRoster() {
        let namesake = User(id: Club.id(5), name: Club.frequent.name)
        let answers = [E.response(Club.frequent)]
        let legacy = [Club.film(11, [Club.row(51, nil, 1, name: Club.frequent.name)]),
                      Club.film(12, [Club.row(52, Club.frequent, 9)], genre: 18)]
        let unique = E.input(answers, history: legacy).calculate()
        #expect(unique.orderedIDs == [Club.id(22), Club.id(21)])
        let ambiguous = E.input(answers, members: Club.members + [namesake], history: legacy).calculate()
        #expect(ambiguous.acceptedCount == 1)
        #expect(ambiguous.coverage == 0)
        #expect(!ambiguous.hasEvidence)
        let removed = E.input(answers, members: [namesake]).calculate()
        let duplicate = E.input(answers, members: Club.members + [Club.frequent]).calculate()
        #expect(removed.acceptedCount == 0)
        #expect(duplicate.acceptedCount == 0)
        let mixed = E.input(answers, members: Club.members + [namesake], history: legacy,
                            sourceMembers: Club.members).calculate()
        #expect(!mixed.hasEvidence)
    }

    @Test func onlySuppliedRowsCanMoveAndHiddenIdentityCollisionsStayNeutral() {
        let answers = [E.response(Club.frequent)]
        let onlyB = E.input(answers, visible: [E.candidates[1]]).calculate()
        #expect(onlyB.orderedIDs == [Club.id(22)])
        #expect(Set(onlyB.reasons.keys) == [Club.id(22)])
        let transferred = E.input(answers, history: E.watched + [E.candidates[1]],
                                  visible: [E.candidates[1]]).calculate()
        #expect(!transferred.hasEvidence)
        #expect(transferred.reasons.isEmpty)
        let duplicate = E.input(answers, backlog: E.candidates + [E.candidates[1]],
                                visible: [E.candidates[1]]).calculate()
        #expect(!duplicate.hasEvidence)
        #expect(duplicate.reasons.isEmpty)
        let empty = E.input(answers, visible: []).calculate()
        #expect(empty.orderedIDs.isEmpty)
        #expect(!empty.hasEvidence)
    }
}
