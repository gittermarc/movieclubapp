import Testing
@testable import filmfreaks

struct MovieSearchClubExplanationTests {
    private typealias Source = MovieDiscoveryOriginFixture
    private typealias Club = MovieTasteClubFixture
    private typealias Fixture = MovieRecommendationFixture
    private let request = Source.request()

    private func ranked(_ pages: [[TMDbMovieResult]], movieID: Int = 201,
                        taste: MovieTasteResult? = nil, mode: MovieRecommendationMode = .standard,
                        endpoint: MovieDiscoveryOrigin.Source = .recommendations) throws -> MovieRankedDiscovery {
        let response = try Fixture.response(pages, source: endpoint)
        let pool = MovieRecommendationPool(response, request: request)
        let rows = MovieRecommendationRanker(taste: taste, mode: mode).external(pool)
        return try #require(rows.first { $0.result.id == movieID })
    }

    private func explain(_ row: MovieRankedDiscovery?) -> MovieSearchClubExplanation {
        MovieSearchClubExplanation(ranked: row, plan: request.seedPlan)
    }

    @Test func commentsAndRecentSeedsNeverImplyApprovalAndSimilarHasItsOwnWording() throws {
        let quiet = try Fixture.taste(.member(Club.quiet.id))
        let pages = [[Source.hit(201, genres: [28])]]
        let row = try ranked(pages, taste: quiet)
        let similar = try ranked(pages, taste: quiet, endpoint: .similar)
        #expect(explain(row).summary == "TMDb empfiehlt den Film zu „Testfilm 11“")
        #expect(explain(row).details.isEmpty)
        #expect(explain(similar).summary == "Ähnlich wie „Testfilm 11“")
        #expect(explain(similar).details.isEmpty)
    }

    @Test func personalSourceNamesOnlyTheActualSeedAndDoesNotExtrapolateAPreference() throws {
        let pages: [[TMDbMovieResult]] = [[], [Source.hit(201, genres: [28])]]
        let member = try Fixture.taste(.member(Club.generous.id))
        let match = try ranked(pages, taste: member)
        let personal = MovieSearchClubExplanation(ranked: match, plan: request.seedPlan, perspective: .personal)
        #expect(personal.summary == "Vorgeschlagen zu „Testfilm 12“")
        #expect(personal.details.isEmpty)

        let similar = try ranked([[Source.hit(201)]], taste: member, endpoint: .similar)
        let fallback = MovieSearchClubExplanation(ranked: similar, plan: request.seedPlan, perspective: .personal)
        #expect(fallback.summary == "Ähnlich wie „Testfilm 11“")
        let wrongPlan = MovieDiscoverySeedPlan(watched: [request.existingWatched[0]])
        let unverified = MovieSearchClubExplanation(ranked: match, plan: wrongPlan, perspective: .personal)
        #expect(unverified.summary == "Ein Vorschlag von TMDb")
        #expect(unverified.details.isEmpty)
    }

    @Test func personalDisclosureUsesSourcePositionsButNeverClubGenreClaims() throws {
        let group = try Fixture.taste(.subset([Club.strict.id, Club.frequent.id]))
        let pages = [[Source.hit(201, genres: [28])], [Source.hit(201, genres: [28])]]
        let row = try ranked(pages, taste: group)
        let personal = MovieSearchClubExplanation(ranked: row, plan: request.seedPlan, perspective: .personal)
        #expect(personal.summary == "Vorgeschlagen zu „Testfilm 11“ und „Testfilm 12“")
        #expect(personal.details == ["In beiden TMDb-Listen steht der Film auf Platz 1."])
        #expect(explain(row).details.count == 2)

        let neutral = try ranked(pages)
        let club = explain(neutral)
        let other = MovieSearchClubExplanation(ranked: neutral, plan: request.seedPlan, perspective: .personal)
        #expect(club.summary == other.summary)
        #expect(club.details == other.details)
        #expect(club != other)
    }

    @Test func titlesFollowOnlyTheActualSourcesAndPositionsPrecedeDeduplication() throws {
        let second = try ranked([[], [Source.hit(201)]])
        #expect(explain(second).summary == "TMDb empfiehlt den Film zu „Testfilm 12“")
        let both = try ranked(Fixture.pages, movieID: 202)
        #expect(explain(both).summary == "Vorgeschlagen zu „Testfilm 11“ und „Testfilm 12“")
        #expect(explain(both).details == [
            "Bei TMDb steht der Film in der ersten Liste auf Platz 2, in der zweiten auf Platz 1."
        ])
        let equal = try ranked([[Source.hit(201)], [], [Source.hit(201)]])
        #expect(explain(equal).summary == "Vorgeschlagen zu „Testfilm 11“ und „Testfilm 13“")
        #expect(explain(equal).details == ["In beiden TMDb-Listen steht der Film auf Platz 1."])
        let all = try ranked([[Source.hit(201)], [Source.hit(201)], [Source.hit(201)]])
        #expect(explain(all).summary == explain(both).summary)
        #expect(explain(all).details == ["TMDb schlägt den Film auch zu „Testfilm 13“ vor."])
    }

    @Test func onlyKnownSupportedGenresOfThisCardCanExplainAPositiveMatch() throws {
        let taste = try Fixture.taste(.subset([Club.strict.id, Club.frequent.id]))
        let pages = [[Source.hit(201, genres: [28, 28])]]
        let row = try ranked(pages, taste: taste)
        #expect(explain(row).details == ["Filme aus dem Genre „Action“ schneiden bei euch überdurchschnittlich ab."])
        let single = try ranked(pages, taste: Fixture.taste(.member(Club.strict.id)))
        let conflict = try ranked(pages, taste: Fixture.taste(.club))
        let negative = try ranked([[Source.hit(201, genres: [18])]], taste: taste)
        let missing = MovieRankedDiscovery(result: Source.hit(201), score: row.score, reasons: row.reasons)
        for unsupported in [single, conflict, negative, missing] {
            #expect(explain(unsupported).details.isEmpty)
        }
    }

    @Test func generalMissingAndInconsistentEvidenceStayGenericEvenWithAKnownGenre() throws {
        let old = MovieRankedDiscovery(result: Source.hit(201, genres: [28]), score: nil, reasons: [.general])
        let row = try ranked([[Source.hit(201)]])
        let mismatched = MovieRankedDiscovery(result: Source.hit(202), score: row.score, reasons: row.reasons)
        let wrongPlan = MovieDiscoverySeedPlan(watched: [request.existingWatched[1]])
        let generic = explain(nil)
        #expect(generic.summary == "Ein Vorschlag von TMDb")
        #expect(generic.details.isEmpty)
        #expect(explain(old) == generic)
        #expect(explain(mismatched) == generic)
        #expect(MovieSearchClubExplanation(ranked: row, plan: wrongPlan) == generic)
        var local = request.existingWatched
        let title = "Die lange Reise der Nacht vor dem ersten Schnee und das stille Haus am Ende der Straße"
        local[0].title = title
        let renamed = MovieSearchClubExplanation(ranked: row, plan: MovieDiscoverySeedPlan(watched: local))
        #expect(renamed.summary == "TMDb empfiehlt den Film zu „\(title)“")
        local[0].title = "  "
        #expect(MovieSearchClubExplanation(ranked: row, plan: MovieDiscoverySeedPlan(watched: local)) == generic)
    }

    @Test func onlyThePromotedCardExplainsVarietyWithoutClaimingANewGenre() throws {
        let pages = [[Source.hit(201, genres: [28]), Source.hit(202, genres: [28]), Source.hit(203)]]
        let original = try ranked(pages, movieID: 203)
        let promoted = try ranked(pages, movieID: 203, mode: .explore)
        let displaced = try ranked(pages, movieID: 202, mode: .explore)
        #expect(explain(original).details.isEmpty)
        #expect(explain(promoted).details == ["Für mehr Abwechslung steht dieser Film weiter vorn."])
        #expect(explain(displaced).details.isEmpty)
    }
}
