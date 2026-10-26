import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollCandidateTests {
    @Test func eligibilityUsesExistingGroupLegacyAndWatchedIdentityRules() throws {
        let first = FilmPollModelSupport.movie(title: "Gleicher Titel")
        let second = FilmPollModelSupport.movie(title: "Gleicher Titel")
        let legacy = FilmPollModelSupport.movie(groupID: nil)
        let foreign = FilmPollModelSupport.movie(groupID: "andere-gruppe")
        let watched = FilmPollModelSupport.movie()
        var dated = FilmPollModelSupport.movie()
        dated.watchedDate = FilmPollModelSupport.now
        let candidates = MovieNightFilmPollCandidates(groupID: FilmPollModelSupport.groupID,
            backlogMovies: [first, first, second, legacy, foreign, watched, dated], watchedMovies: [watched])
        #expect(candidates.eligibleMovieIDs == Set([first.id, second.id, legacy.id]))
        #expect(candidates.availability(movieID: foreign.id) == .outsideGroup)
        #expect(candidates.availability(movieID: watched.id) == .watched)
        #expect(candidates.availability(movieID: dated.id) == .watched)
        #expect(candidates.availability(movieID: UUID()) == .removed)
        let optionIDs = [first.id: UUID(), second.id: UUID()]
        let options = try candidates.options(selectedMovieIDs: [second.id, first.id, second.id], optionIDsByMovieID: optionIDs)
        #expect(options.map { $0.movieRef.movieId } == [second.id, first.id])
        #expect(options.map(\.id) == [optionIDs[second.id]!, optionIDs[first.id]!])
        for id in [foreign.id, watched.id, dated.id, UUID()] {
            #expect(throws: MovieNightPollError.self) { _ = try candidates.options(selectedMovieIDs: [first.id, id]) }
        }
    }

    @Test func publishedPresetIsAnIndependentSnapshotAndAReferenceDoesNotConferEligibility() throws {
        let first = FilmPollModelSupport.movie(title: "Eins")
        let second = FilmPollModelSupport.movie(title: "Zwei")
        var preset = MovieRoulettePreset(groupId: FilmPollModelSupport.groupID, name: "Originalauswahl",
            sortIndex: 0, movieRefs: [.init(movie: first), .init(movie: second)], updatedAt: FilmPollModelSupport.now)
        let candidates = MovieNightFilmPollCandidates(groupID: FilmPollModelSupport.groupID, backlogMovies: [first, second])
        let options = try candidates.options(preset: preset)
        let request = try MovieNightFilmPollCreationRequest(event: FilmPollModelSupport.event(),
            creatorID: FilmPollModelSupport.creator, title: "Filmwahl", options: options,
            source: .init(presetID: preset.id, name: preset.name), now: FilmPollModelSupport.now)
        preset.name = "Umbenannt"
        preset.movieRefs = []
        guard case .create(let poll) = request.command.mutation else { Issue.record("Expected create"); return }
        let snapshot = try poll.filmContent()
        #expect(snapshot.source?.name == "Originalauswahl")
        #expect(snapshot.options == options)
        #expect(snapshot.options.map { $0.movieRef.movieId } == [first.id, second.id])
        let afterDelete = MovieNightFilmPollCandidates(groupID: FilmPollModelSupport.groupID, backlogMovies: [first])
        let stalePreset = MovieRoulettePreset(groupId: FilmPollModelSupport.groupID, name: "Stale", sortIndex: 0,
            movieRefs: [.init(movie: first), .init(movie: second)])
        #expect(throws: MovieNightPollError.self) { _ = try afterDelete.options(preset: stalePreset) }
        var foreignPreset = stalePreset
        foreignPreset.groupId = "andere-gruppe"
        #expect(throws: MovieNightPollError.invalidContext) { _ = try candidates.options(preset: foreignPreset) }
    }
}
