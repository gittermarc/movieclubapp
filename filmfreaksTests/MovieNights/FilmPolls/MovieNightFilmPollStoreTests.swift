import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightFilmPollStoreTests {
    @Test func currentMembersVoteIndependentlyOfParticipationWithoutChangingOtherDomains() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let options = try poll.filmContent().options
            f.nights.responsesByGroup[f.group] = [MovieNightResponse(eventId: f.event.id,
                userId: f.namesake.id, userName: f.namesake.name, decision: .declined,
                respondedAt: PollTestSupport.now)]
            f.nights.persist()
            await f.nights.flushPendingPersistence()
            let before = try await f.local.loadConfirmed()
            let moviesBefore = f.movies.movies
            let backlogBefore = f.movies.backlogMovies
            let key = RatingDraftKey(groupId: f.group, movieId: f.backlog.id, reviewerId: f.member.id)
            let drafts = RatingDraftStore(rootURL: f.resources.rootURL)
            _ = try await drafts.load(key: key)
            let draft = RatingDraft(key: key, content: .init(comment: "Unveränderter Entwurf"),
                updatedAt: PollTestSupport.now, baseline: f.backlog.ratings.first)
            try drafts.stage(draft)
            try await drafts.flush()
            let first = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
                memberID: f.member.id, favoriteOptionIDs: options.map(\.id), now: PollTestSupport.now)
            let accepted = await f.nights.performPoll(first, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(accepted == .confirmed(first.id))
            f.users.selectedUser = f.namesake
            let second = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
                memberID: f.namesake.id, favoriteOptionIDs: [], now: PollTestSupport.now)
            let peer = await f.nights.performPoll(second, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(peer == .confirmed(second.id))
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollBallotsByGroup[f.group]?.count == 2)
            #expect(saved.eventsByGroup == before.eventsByGroup)
            #expect(saved.responsesByGroup == before.responsesByGroup)
            #expect(saved.presetsByGroup == before.presetsByGroup)
            #expect(saved.activityByGroup == before.activityByGroup)
            #expect(f.movies.movies == moviesBefore)
            #expect(f.movies.backlogMovies == backlogBefore)
            let reopened = RatingDraftStore(rootURL: f.resources.rootURL)
            let savedDraft = try await reopened.load(key: key)
            #expect(savedDraft == draft)
        }
    }

    @Test func sameMemberDeviceConflictAndReadBackRetryKeepOneStableCreation() async throws {
        try await withPlanningFixture { f in
            var second = Movie(title: "Weiterer Film", year: "2026")
            second.groupId = f.group
            f.movies.backlogMovies = [f.backlog, second]
            let create = try FilmPollTestSupport.command(event: f.event, movies: f.movies.backlogMovies)
            f.files.failWrite("movieNights.json", readBack: true)
            let failed = await f.nights.performPoll(create, authority: f.planningAuthority(), now: PollTestSupport.now)
            if case .storageFailure = failed {} else { Issue.record("Nur der tatsächliche Read-back bestätigt die Anlage.") }
            let retry = await f.nights.performPoll(create, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(retry == .confirmed(create.id))
            let repeated = await f.nights.performPoll(create, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(repeated == .confirmed(create.id))
            let pollValue = f.nights.pollsByGroup[f.group]?.first
            let poll = try #require(pollValue)
            let secondNights = MovieNightStore(useCloud: false, persistence: f.local, defaults: f.resources.defaults,
                contextProvider: { f.movies.ratingWriteContext })
            await secondNights.initialLoadTask?.value
            secondNights.activate(context: f.movies.ratingWriteContext)
            let options = try poll.filmContent().options
            let first = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
                memberID: f.member.id, favoriteOptionIDs: [options[0].id], now: PollTestSupport.now)
            let stale = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
                memberID: f.member.id, favoriteOptionIDs: [options[1].id], now: PollTestSupport.now)
            let accepted = await f.nights.performPoll(first, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(accepted == .confirmed(first.id))
            let conflicting = await secondNights.performPoll(stale,
                authority: f.planningAuthority(nights: secondNights), now: PollTestSupport.now)
            if case .conflict = conflicting {} else { Issue.record("Ein fremder eigener Gerätestand darf keine Union oder Ersetzung erzwingen.") }
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollsByGroup[f.group]?.count == 1)
            #expect(saved.pollRecords.count == 2)
            #expect(saved.pollBallotsByGroup[f.group]?.first?.revision == first.id)
            await secondNights.flushPendingPersistence()
        }
    }

    @Test(arguments: ["cancelled", "completed", "quarantined"])
    func targetChangeWhileAccessWaitsRetiresTheOpenVote(kind: String) async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let options = try poll.filmContent().options
            let answer = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
                memberID: f.member.id, favoriteOptionIDs: [options[0].id], now: PollTestSupport.now)
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let task = Task { await f.nights.performPoll(answer, authority: f.planningAuthority(), now: PollTestSupport.now) }
            try await dataSafetyEventually("Filmstimme wartet an der ursprünglichen Rechteprüfung.") { gate.isHolding }
            var terminal = f.event
            switch kind {
            case "cancelled": terminal.status = .cancelled
            case "completed": terminal = try CompletionTestData.completed(f.event)
            default: terminal.completionPayload = .init(cloudString: "unreadable completion")
            }
            f.nights.eventsByGroup[f.group] = [terminal]
            gate.release()
            let result = await task.value
            if case .conflict = result {} else { Issue.record("Absage und Abschluss sperren bereits geöffnete Filmstimmen.") }
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollBallotsByGroup[f.group]?.isEmpty ?? true)
            #expect(saved.pollsByGroup[f.group] == [poll])
            #expect(saved.pollRecords.count == 1)
        }
    }

    @Test func acceptedCompletionIntentBlocksFilmVotesBeforeItsEventWrite() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let option = try poll.filmContent().options[0]
            f.control.holdAt = .intent
            let completion = try f.request()
            let task = Task { await f.coordinator.complete(completion) }
            try await dataSafetyEventually("Haltbarer Abschlussintent muss kontrolliert pausieren.") { f.control.stepGate.isHolding }
            let answer = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
                memberID: f.member.id, favoriteOptionIDs: [option.id], now: PollTestSupport.now)
            let result = await f.nights.performPoll(answer, authority: f.planningAuthority(), now: PollTestSupport.now)
            let blocked: Bool
            if case .conflict = result { blocked = true } else { blocked = false }
            f.control.stepGate.release()
            _ = await task.value
            #expect(blocked)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollBallotsByGroup[f.group]?.isEmpty ?? true)
            #expect(saved.pollsByGroup[f.group] == [poll])
        }
    }
}
