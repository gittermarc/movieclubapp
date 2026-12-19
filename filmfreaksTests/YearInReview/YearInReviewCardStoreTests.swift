#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewCardStoreTests {
    private typealias Club = YearInReviewHistory

    @Test func aSameTurnProfileRoundTripRevokesClubAndPersonalCards() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let club = try await model.finishedSnapshot()
        for perspective in [YearInReviewPerspective.club, .personal] {
            if perspective == .personal { try await model.openPersonalYear() }
            let previous = try model.chooseHistoryCardExtras(perspective)
            let generation = model.generation
            setup.users.selectedUser = Club.b
            setup.users.selectedUser = Club.a
            #expect(model.generation != generation)
            #expect(model.snapshot == club)
            #expect(model.perspective == .club)
            model.openCard(generation: generation)
            model.expectRetiredCard(previous)
            let fresh = try model.openDefaultHistoryCard(.club)
            #expect(fresh != previous)
            model.closeCard(cardID: fresh)
        }
    }

    @Test func rosterChangesRevokePermissionEvenWhenTheFilmRevisionIsUnchanged() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let initial = try await model.finishedSnapshot()
        try await model.openPersonalYear()
        let beforeRename = try model.chooseHistoryCardExtras(.personal)
        setup.users.users = [Club.a, User(id: Club.b.id, name: "Sam"), Club.c]
        model.expectRetiredCard(beforeRename)
        _ = try await model.finishedSnapshot()
        #expect(model.perspective == .personal)
        let beforeRemoval = try model.chooseHistoryCardExtras(.personal)
        setup.users.users = [Club.b, Club.c]
        setup.users.users = Club.members
        let restored = try await model.finishedSnapshot()
        #expect(restored.report.libraryRevision == initial.report.libraryRevision)
        #expect(model.perspective == .club)
        model.expectRetiredCard(beforeRemoval)
        try await model.openPersonalYear()
        let fresh = try model.openDefaultHistoryCard(.personal)
        #expect(fresh != beforeRename && fresh != beforeRemoval)
    }

    @Test func aReplacedTitleAndAnInterveningBacklogCollisionEachRequireANewChoice() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = nil
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let initial = try await model.finishedSnapshot()
        let original = try model.chooseHistoryCardExtras(.club)
        let movies = setup.movies
        let location = movies.movies.firstIndex { $0.id == Club.id(13) }
        let position = try #require(location)
        movies.movies[position].title = "Welle"
        model.expectRetiredCard(original)
        let changed = try await model.finishedSnapshot()
        #expect(changed.report.libraryRevision != initial.report.libraryRevision)
        model.openCard(generation: model.generation)
        let edited = try #require(model.cardEditor)
        let renewed = try #require(model.cardID)
        #expect(edited.titleCandidate == "Welle")
        #expect(!edited.isSelected(.title))
        #expect(!edited.isSelected(.average))
        model.setCardOption(.title, enabled: true, cardID: renewed)
        #expect(model.cardEditor?.isSelected(.title) == true)
        movies.backlogMovies = [movies.movies[position]]
        movies.backlogMovies = []
        let restored = try await model.finishedSnapshot()
        #expect(restored.report.totals == changed.report.totals)
        model.expectRetiredCard(renewed)
        model.openCard(generation: model.generation)
        #expect(model.cardEditor?.isSelected(.title) == false)
    }

    @Test func observedAccessLossCannotBeUndoneByRestoringTheReadGate() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let movies = setup.movies
        let key = movies.groupKey(movies.currentGroupId)
        let first = try model.chooseHistoryCardExtras(.club)
        movies.ratingRestoreErrors[key] = "Unlesbar"
        #expect(model.cardEditor == nil)
        #expect(!model.canOpenCard)
        movies.ratingRestoreErrors.removeValue(forKey: key)
        model.expectRetiredCard(first)
        let second = try model.chooseHistoryCardExtras(.club)
        movies.cacheLoadErrors[key] = "Unlesbar"
        model.setCardOption(.month, enabled: false, cardID: second)
        movies.cacheLoadErrors.removeValue(forKey: key)
        _ = try await model.finishedSnapshot()
        model.expectRetiredCard(second)
        let third = try model.chooseHistoryCardExtras(.club)
        setup.users.activeRefreshContext = nil
        #expect(model.cardID == nil)
        setup.users.activeRefreshContext = movies.ratingWriteContext
        model.expectRetiredCard(third)
        let fourth = try model.chooseHistoryCardExtras(.club)
        movies.isRepairingMovieCache = true
        movies.isRepairingMovieCache = false
        _ = try await model.finishedSnapshot()
        model.expectRetiredCard(fourth)
    }
}
#endif
