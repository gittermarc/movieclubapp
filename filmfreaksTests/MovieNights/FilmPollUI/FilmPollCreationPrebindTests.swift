import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollCreationPrebindTests {
    @Test(arguments: ["candidateRemoval", "candidateReference", "target"])
    func changedThenRestoredSourceBeforeDomainBindingCannotReviveTheSubmittedCommand(kind: String) async throws {
        try await withPlanningFixture { f in
            FilmPollUISupport.addSecondMovie(f)
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            var submittedAuthority: MovieNightPlanningAuthority?
            let model = MovieNightFilmPollCreateModel(authority: f.planningAuthority(),
                nights: f.nights, movies: f.movies, users: f.users, eventID: f.event.id,
                makeAuthority: { f.planningAuthority() }, now: { PollTestSupport.now },
                perform: { command, authority in
                    submittedAuthority = authority
                    // Deliberately pause before performPoll can bind its source
                    // lease, including the initial-load await at its entry.
                    await gate.wait()
                    return await f.nights.performPoll(command, authority: authority,
                        now: PollTestSupport.now)
                })
            FilmPollUISupport.prepare(model, f)
            let input = model.draft
            let before = try await f.local.loadConfirmed()
            let task = Task { await model.save() }
            try await dataSafetyEventually("Film creation pauses before the store binds its source lease.") { gate.isHolding }
            let authority = try #require(submittedAuthority)
            let command = try #require(model.submission)
            #expect(authority.isCurrent && model.isSaving)
            switch kind {
            case "candidateRemoval":
                let original = f.movies.backlogMovies
                f.movies.backlogMovies = [f.backlog]
                f.movies.backlogMovies = original
            case "candidateReference":
                let original = f.movies.backlogMovies
                var changed = original
                changed[1].title = "Geänderter Kandidat während der Veröffentlichung"
                f.movies.backlogMovies = changed
                f.movies.backlogMovies = original
            default:
                var changed = f.event
                changed.proposedStart = f.event.proposedStart.addingTimeInterval(86_400)
                f.nights.eventsByGroup[f.group] = [changed]
                f.nights.eventsByGroup[f.group] = [f.event]
            }
            #expect(!authority.isCurrent)
            gate.release()
            await task.value
            #expect(!model.isComplete && !model.canSave)
            var retainedInput = input
            if kind != "target" { retainedInput.confirmsCandidates = false }
            #expect(model.draft == retainedInput && model.submission == command)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollRecords.isEmpty)
            #expect(saved.pollsByGroup[f.group]?.isEmpty ?? true)
            #expect(saved.eventsByGroup == before.eventsByGroup)
        }
    }
}
