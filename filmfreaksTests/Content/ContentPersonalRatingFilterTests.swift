import Foundation
import Testing
@testable import filmfreaks

nonisolated struct ContentPersonalRatingFilterTests {
    @Test func personalPersonAndSearchFiltersUseIntersection() {
        let marc = User(name: "Marc")
        let anna = User(name: "Anna")
        let byAnna = Rating(reviewerId: anna.id, reviewerName: anna.name, scores: [:], comment: "Text")
        let byMarc = Rating(reviewerId: marc.id, reviewerName: marc.name, scores: [:], fazitScore: 8)
        let expected = Movie(title: "Arrival Drama", year: "2016", ratings: [byAnna])
        let alreadySubmitted = Movie(title: "Arrival selbst bewertet", year: "2016", ratings: [byAnna, byMarc])
        let wrongPerson = Movie(title: "Arrival ohne Anna", year: "2016")
        let wrongSearch = Movie(title: "Interstellar", year: "2014", ratings: [byAnna])
        let context = makeContext(selected: marc, members: [marc, anna])

        let snapshot = build(
            watched: [wrongSearch, wrongPerson, alreadySubmitted, expected],
            context: context, person: anna, search: "arrival"
        )

        #expect(snapshot.watchedItems.map(\.movieId) == [expected.id])
        #expect(snapshot.watchedItems.first?.ownRatingStatus == .missing)
        #expect(snapshot.watchedEmptyState == nil)
    }

    @Test func backlogIgnoresPersonalFilterAndKeepsSuggestedByAndSearch() {
        let marc = User(name: "Marc")
        let anna = User(name: "Anna")
        let wanted = Movie(title: "Arrival", year: "2016", suggestedBy: "aNnA")
        let otherSuggestion = Movie(title: "Arrival 2", year: "2017", suggestedBy: "Marc")
        let otherTitle = Movie(title: "Dune", year: "2021", suggestedBy: "Anna")
        let snapshot = build(
            watched: [], backlog: [otherSuggestion, otherTitle, wanted],
            context: makeContext(selected: marc, members: [marc, anna]), person: anna,
            backlogSearch: "arrival"
        )

        #expect(snapshot.backlogItems.map(\.movieId) == [wanted.id])
        #expect(snapshot.backlogItems.first?.ownRatingStatus == .unavailable)
        #expect(snapshot.backlogEmptyState == nil)
    }

    @Test func unavailableProfileDoesNotLabelTheCollectionAsMissing() {
        let movie = Movie(title: "Arrival", year: "2016")
        let filtered = build(watched: [movie], context: .unavailable)
        let unfiltered = build(watched: [movie], context: .unavailable, filter: .all)

        #expect(filtered.watchedItems.isEmpty)
        #expect(filtered.watchedEmptyState == .needsMember)
        #expect(unfiltered.watchedItems.map(\.movieId) == [movie.id])
        #expect(unfiltered.watchedItems.first?.ownRatingStatus == .unavailable)
    }

    @Test func ambiguousLegacyIsNeitherSubmittedNorClassifiedAsMissing() {
        let marc = User(name: "Marc")
        let namesake = User(name: "Marc")
        let ambiguous = Movie(
            title: "Unklar", year: "2024", ratings: [Rating(reviewerName: "Marc", scores: [:])]
        )
        let missing = Movie(title: "Fehlt", year: "2024")
        let context = makeContext(selected: marc, members: [marc, namesake])
        let filtered = build(watched: [ambiguous, missing], context: context)
        let all = build(watched: [ambiguous, missing], context: context, filter: .all)

        #expect(filtered.watchedItems.map(\.movieId) == [missing.id])
        #expect(all.watchedItems.first(where: { $0.movieId == ambiguous.id })?.ownRatingStatus == .ambiguous)
    }

    @Test func personFilterUsesTheSameIdentityAndAmbiguousLegacyRulesAsThePersonalStatus() {
        let marc = User(name: "Marc")
        let namesake = User(name: "Marc")
        let own = Movie(
            title: "Eigener Text", year: "2024",
            ratings: [Rating(reviewerId: marc.id, reviewerName: "Alter Name", scores: [:], comment: "Text")]
        )
        let foreign = Movie(
            title: "Fremder Beitrag", year: "2024",
            ratings: [Rating(reviewerId: namesake.id, reviewerName: marc.name, scores: [.music: 3])]
        )
        let ambiguous = Movie(
            title: "Legacy", year: "2024", ratings: [Rating(reviewerName: marc.name, scores: [:])]
        )

        let snapshot = build(
            watched: [foreign, ambiguous, own],
            context: makeContext(selected: marc, members: [marc, namesake]), filter: .all, person: marc
        )

        #expect(snapshot.watchedItems.map(\.movieId) == [own.id])
        #expect(snapshot.watchedItems.first?.ownRatingStatus == .submitted)
    }

    @Test func personFilterWithNoMembersUsesStableIDsWithoutInferringLegacyOwnership() {
        let member = User(name: "Marc")
        let stable = Movie(
            title: "Stabile Identität", year: "2024",
            ratings: [Rating(reviewerId: member.id, reviewerName: "Alter Name", scores: [:])]
        )
        let legacy = Movie(
            title: "Legacy", year: "2024", ratings: [Rating(reviewerName: member.name, scores: [:])]
        )

        let snapshot = build(
            watched: [legacy, stable], context: .unavailable, filter: .all, person: member
        )

        #expect(snapshot.watchedItems.map(\.movieId) == [stable.id])
        #expect(snapshot.watchedItems.first?.ownRatingStatus == .unavailable)
    }

    @Test func distinctEmptyStatesDescribeOnlyTheRestrictionThatRemovedTheResults() {
        let marc = User(name: "Marc")
        let context = makeContext(selected: marc, members: [marc])
        let submitted = Movie(
            title: "Arrival", year: "2016",
            ratings: [Rating(reviewerId: marc.id, reviewerName: marc.name, scores: [:])]
        )
        let missing = Movie(title: "Dune", year: "2021")

        #expect(build(watched: [], context: context).watchedEmptyState == .emptySource)
        #expect(build(watched: [submitted], context: context).watchedEmptyState == .noMissingOwnRatings)
        #expect(build(watched: [missing], context: context, search: "unbekannt").watchedEmptyState == .noMatches)
        #expect(build(watched: [submitted], context: context, filter: .all).watchedEmptyState == nil)
    }

    private func makeContext(selected: User, members: [User]) -> ContentPersonalRatingContext {
        ContentPersonalRatingContext(
            groupId: nil, userGroupId: nil, selectedUser: selected, members: members,
            writeContext: .init(groupId: nil, activationID: UUID())
        )
    }

    private func build(
        watched: [Movie], backlog: [Movie] = [], context: ContentPersonalRatingContext,
        filter: ContentPersonalRatingFilter = .missingOwnRating, person: User? = nil,
        search: String = "", backlogSearch: String = ""
    ) -> ContentMovieItemsSnapshot {
        ContentMovieItemsSnapshotBuilder.build(
            input: .init(
                watchedMovies: watched, backlogMovies: backlog,
                watchedSearchText: search, backlogSearchText: backlogSearch,
                filterByUser: person, sort: .titleAZ, ratingDisplayMode: .ratingAverage,
                showTMDbRatingsInLists: false, personalContext: context, personalFilter: filter
            ), searchIndex: MovieSearchIndexCache()
        )
    }
}
