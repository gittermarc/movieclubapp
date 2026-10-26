import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightFilmPollTargetTests {
    @Test func publishedPresetSnapshotSurvivesRenameDeletionAndEventInformationChanges() async throws {
        try await withPlanningFixture { f in
            var second = Movie(title: "Zweiter Film", year: "2026")
            second.groupId = f.group
            f.movies.backlogMovies = [f.backlog, second]
            let presetValue = f.nights.saveRoulettePreset(groupId: f.group, name: "Originalauswahl",
                movieRefs: f.movies.backlogMovies.map { MovieNightMovieRef(movie: $0) })
            let preset = try #require(presetValue)
            await f.nights.flushPendingPersistence()
            let initiallySaved = try await f.local.loadConfirmed()
            #expect(initiallySaved.presetsByGroup[f.group] == [preset])
            let candidates = MovieNightFilmPollCandidates(groupID: f.group,
                backlogMovies: f.movies.backlogMovies, watchedMovies: f.movies.movies)
            let options = try candidates.options(preset: preset)
            let create = try MovieNightPollCommand.createFilmPoll(event: f.event, creatorID: f.member.id,
                title: "Aus gespeicherter Auswahl", options: options,
                source: .init(presetID: preset.id, name: preset.name), now: PollTestSupport.now)
            let accepted = await f.nights.performPoll(create, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(accepted == .confirmed(create.id))
            let poll = try FilmPollTestSupport.poll(create)
            let changedRefs = [MovieNightMovieRef(movie: second)]
            let changedValue = f.nights.saveRoulettePreset(groupId: f.group, presetId: preset.id,
                name: "Andere Auswahl", movieRefs: changedRefs)
            let changedPreset = try #require(changedValue)
            await f.nights.flushPendingPersistence()
            let afterEdit = try await f.local.loadConfirmed()
            #expect(changedPreset.id == preset.id)
            #expect(changedPreset.name == "Andere Auswahl")
            #expect(changedPreset.movieRefs == changedRefs)
            #expect(afterEdit.presetsByGroup[f.group] == [changedPreset])
            #expect(afterEdit.pollsByGroup[f.group] == [poll])
            f.nights.deleteRoulettePreset(groupId: f.group, presetId: preset.id)
            await f.nights.flushPendingPersistence()
            let afterDeletion = try await f.local.loadConfirmed()
            #expect(afterDeletion.presetsByGroup[f.group]?.isEmpty ?? true)
            #expect(afterDeletion.pollsByGroup[f.group] == [poll])
            let reopened = MovieNightLocalPersistence(baseDirectory: f.resources.rootURL.appendingPathComponent("nights"),
                fileAccess: f.files.nightAccess)
            let afterReopen = try await reopened.loadConfirmed()
            #expect(afterReopen.presetsByGroup[f.group]?.isEmpty ?? true)
            #expect(afterReopen.pollsByGroup[f.group] == [poll])
            let patch = MovieNightEventChange(baseline: f.event,
                proposedStart: f.event.proposedStart.addingTimeInterval(86_400), note: .set("Neue Information"))
            let edited = await f.nights.apply(patch, authority: f.planningAuthority())
            #expect(edited == .confirmed(patch.operationID))
            let answer = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
                memberID: f.member.id, favoriteOptionIDs: [options[0].id], now: PollTestSupport.now)
            let voted = await f.nights.performPoll(answer, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(voted == .confirmed(answer.id))
            await f.nights.flushPendingPersistence()
            let saved = try await f.local.loadConfirmed()
            let savedValue = saved.pollsByGroup[f.group]?.first
            let savedPoll = try #require(savedValue)
            let content = try savedPoll.filmContent()
            let expectedSource = MovieNightFilmPollSource(presetID: preset.id, name: "Originalauswahl")
            #expect(savedPoll == poll)
            #expect(content.source == expectedSource)
            #expect(content.options == options)
            #expect(content.originalSuggestedMovie == f.event.suggestedMovie)
            #expect(saved.pollBallotsByGroup[f.group]?.first?.revision == answer.id)
            #expect(saved.presetsByGroup[f.group]?.isEmpty ?? true)
        }
    }

    @Test(arguments: ["foreign", "removed", "watched"])
    func aMovieReferenceDoesNotAuthorizePublication(kind: String) async throws {
        try await withPlanningFixture { f in
            var candidate = Movie(title: "Gleicher Titel ist keine Identität", year: "2026")
            candidate.groupId = kind == "foreign" ? "another-group" : f.group
            if kind == "foreign" { f.movies.backlogMovies.append(candidate) }
            if kind == "watched" { f.movies.movies.append(candidate) }
            let create = try FilmPollTestSupport.command(event: f.event, movies: [f.backlog, candidate])
            let result = await f.nights.performPoll(create, authority: f.planningAuthority(), now: PollTestSupport.now)
            if case .conflict = result {} else { Issue.record("Nur der aktuelle zulässige Backlog erlaubt Kandidatenpublikation.") }
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollsByGroup[f.group]?.isEmpty ?? true)
            #expect(saved.pollRecords.isEmpty)
            #expect(saved.eventsByGroup[f.group] == [f.event])
        }
    }

    @Test func admittedFilmVoteBlocksCompletionBeforeItsIntentCanBeAccepted() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let options = try poll.filmContent().options
            let completion = try f.request()
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let answer = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
                memberID: f.member.id, favoriteOptionIDs: [options[0].id], now: PollTestSupport.now)
            let task = Task { await f.nights.performPoll(answer, authority: f.planningAuthority(), now: PollTestSupport.now) }
            try await dataSafetyEventually("Die Filmstimmenzulassung muss vor dem Commit warten.") { gate.isHolding }
            let blocked = await f.coordinator.complete(completion)
            let entries = try f.journal.entries()
            gate.release()
            let voted = await task.value
            #expect(blocked.status == .conflict)
            #expect(entries.isEmpty)
            #expect(voted == .confirmed(answer.id))
            #expect(f.movies.movies == [f.watched])
        }
    }

    @Test func profileRoundTripAndMembershipLossInvalidateTheOriginalFilmOperation() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let options = try poll.filmContent().options
            let answer = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
                memberID: f.member.id, favoriteOptionIDs: [options[0].id], now: PollTestSupport.now)
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let task = Task { await f.nights.performPoll(answer, authority: f.planningAuthority(), now: PollTestSupport.now) }
            try await dataSafetyEventually("Originalprofil wartet an der Zugriffsprüfung.") { gate.isHolding }
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            f.users.users = [f.namesake]
            f.users.users = [f.member, f.namesake]
            gate.release()
            let result = await task.value
            #expect(result == .invalidContext)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollBallotsByGroup[f.group]?.isEmpty ?? true)
        }
    }
}
