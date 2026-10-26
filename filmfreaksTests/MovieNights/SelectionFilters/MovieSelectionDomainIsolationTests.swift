import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSelectionDomainIsolationTests {
    @Test func filteringLeavesRealSnapshotsBallotsMovieFilesAndDefaultsExactlyIntact() async throws {
        try await withPlanningFixture { f in
            let movies = localMovies(f)
            f.movies.backlogMovies = movies
            f.persistence.flushPendingWritesForTesting()
            let preset = try #require(f.nights.saveRoulettePreset(groupId: f.group, name: "Originalauswahl",
                movieRefs: movies.map { MovieNightMovieRef(movie: $0) }))
            await f.nights.flushPendingPersistence()
            let creation = try FilmPollTestSupport.command(event: f.event, movies: movies,
                source: .init(presetID: preset.id, name: preset.name))
            let created = await f.nights.performPoll(creation, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(created == .confirmed(creation.id))
            let poll = try #require(f.nights.pollsByGroup[f.group]?.first)
            let options = try poll.filmContent().options
            let vote = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
                memberID: f.member.id, favoriteOptionIDs: [options[0].id], now: PollTestSupport.now)
            let voted = await f.nights.performPoll(vote, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(voted == .confirmed(vote.id))
            await f.nights.flushPendingPersistence()
            let before = try await f.local.loadConfirmed()
            let nightSnapshot = GroupScopedStorage.movieNightSnapshotURL(
                baseDirectory: f.resources.rootURL.appendingPathComponent("nights"))
            let paths = [f.persistence.fileURLForTesting(kind: .watchedMovies, groupId: f.group),
                f.persistence.fileURLForTesting(kind: .backlogMovies, groupId: f.group),
                nightSnapshot]
            let bytes = try paths.map { try Data(contentsOf: $0) }
            let defaults = f.resources.defaults.dictionaryRepresentation() as NSDictionary
            let session = MovieSelectionFilterSession(reader: MovieSelectionCacheReader { _ in .init(status: .missing) })
            session.update(movies: movies, context: .init(context: f.movies.ratingWriteContext,
                memberID: f.member.id, profileActivationID: f.users.groupActivationID))
            session.state.genreIDs = [18]
            #expect(session.poolIDs == Set(movies.prefix(2).map(\.id)))
            session.state.maximumRuntimeMinutes = 120
            await session.waitForPendingCacheReads()
            #expect(session.poolIDs.isEmpty)
            #expect(session.unknownIDs == Set(movies.prefix(2).map(\.id)))
            session.state.includeUnknown = true
            #expect(session.poolIDs == Set(movies.prefix(2).map(\.id)))
            session.state = MovieSelectionFilterState()
            #expect(session.poolIDs == Set(movies.map(\.id)))
            session.stop()
            let after = try await f.local.loadConfirmed()
            let afterBytes = try paths.map { try Data(contentsOf: $0) }
            let afterDefaults = f.resources.defaults.dictionaryRepresentation() as NSDictionary
            #expect(after == before)
            #expect(afterBytes == bytes)
            #expect(afterDefaults == defaults)
            #expect(f.movies.backlogMovies == movies)
            #expect(f.movies.movies == [f.watched])
            #expect(f.nights.roulettePreset(for: f.group, presetId: preset.id) == preset)
        }
    }

    @Test func presetIsOnlyASourceAndHiddenExplicitChoicesRemainTheExactPublishedSubset() async throws {
        try await withPlanningFixture { f in
            let movies = localMovies(f)
            f.movies.backlogMovies = movies
            f.persistence.flushPendingWritesForTesting()
            let preset = try #require(f.nights.saveRoulettePreset(groupId: f.group, name: "Drei Filme",
                movieRefs: movies.map { MovieNightMovieRef(movie: $0) }))
            await f.nights.flushPendingPersistence()
            let before = try await f.local.loadConfirmed()
            let model = FilmPollUISupport.creation(f, eventID: f.event.id, presetID: preset.id)
            #expect(model.draft.selectedMovieIDs.isEmpty)
            let session = MovieSelectionFilterSession(reader: MovieSelectionCacheReader { _ in .init(status: .missing) })
            session.update(movies: movies, context: .init(context: f.movies.ratingWriteContext,
                memberID: f.member.id, profileActivationID: f.users.groupActivationID))
            session.state.genreIDs = [18]
            for movie in movies where session.includes(movie.id) { model.toggle(movie.id) }
            let selected = model.draft.selectedMovieIDs
            #expect(Set(selected) == Set(movies.prefix(2).map(\.id)))
            session.state.genreIDs = [35]
            #expect(session.poolIDs == [movies[2].id])
            #expect(model.draft.selectedMovieIDs == selected)
            #expect(model.selectedRows.map(\.id) == selected)
            model.confirmTarget()
            model.edit { $0.confirmsCandidates = true }
            await model.save()
            #expect(model.isComplete)
            let saved = try await f.local.loadConfirmed()
            let poll = try #require(saved.pollsByGroup[f.group]?.first)
            let content = try poll.filmContent()
            #expect(content.options.map { $0.movieRef.movieId } == selected)
            #expect(!content.options.contains { $0.movieRef.movieId == movies[2].id })
            #expect(saved.presetsByGroup == before.presetsByGroup)
            #expect(saved.eventsByGroup == before.eventsByGroup)
            #expect(saved.responsesByGroup == before.responsesByGroup)
            #expect(saved.pollBallotsByGroup == before.pollBallotsByGroup)
            #expect(f.movies.backlogMovies == movies)
            #expect(f.movies.movies == [f.watched])
            session.stop()
        }
    }

    private func localMovies(_ f: CompletionWorkflowFixture) -> [Movie] {
        var first = f.backlog
        first.genreIds = [18]
        var second = Movie(title: "Zweites Drama", year: "2026", genreIds: [18])
        second.groupId = f.group
        var third = Movie(title: "Komödie", year: "2026", genreIds: [35])
        third.groupId = f.group
        return [first, second, third]
    }
}
