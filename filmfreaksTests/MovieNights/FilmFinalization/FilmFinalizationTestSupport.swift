import Foundation
import Testing
@testable import filmfreaks

@MainActor
enum FilmFinalizationTestSupport {
    static func model(_ poll: MovieNightPoll,
        fixture f: CompletionWorkflowFixture
    ) -> MovieNightFilmPollFinalizationModel {
        MovieNightFilmPollFinalizationModel(poll: poll, authority: f.planningAuthority(),
            movies: f.movies, nights: f.nights, users: f.users,
            makeAuthority: { f.planningAuthority() }, now: { PollTestSupport.now })
    }

    static func nonNightFileBytes(_ f: CompletionWorkflowFixture) throws -> [String: Data] {
        let root = f.resources.rootURL
        guard let enumerator = FileManager.default.enumerator(at: root,
            includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]) else {
            throw MovieNightPollError.storage
        }
        var result: [String: Data] = [:]
        for case let url as URL in enumerator {
            let relative = String(url.path.dropFirst(root.path.count + 1))
            guard !relative.hasPrefix("nights/"),
                  try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else { continue }
            result[relative] = try Data(contentsOf: url)
        }
        return result
    }

    static func plan(_ poll: MovieNightPoll, fixture f: CompletionWorkflowFixture,
        optionIndex: Int = 0,
        method: MovieNightFilmPollSelectionMethod = .noVotesRoulette
    ) throws -> MovieNightPollFinalizationPlan {
        let options = try poll.filmContent().options
        return try MovieNightPollFinalizationPlan(baseline: poll,
            selectedOptionID: options[optionIndex].id, actorID: f.member.id,
            actorName: f.member.name, memberIDs: Set(f.users.users.map(\.id)),
            ballots: f.nights.pollBallotsByGroup[f.group] ?? [],
            candidates: MovieNightFilmPollCandidates(groupID: f.group,
                backlogMovies: f.movies.backlogMovies, watchedMovies: f.movies.movies),
            event: f.currentPlanningEvent(), method: method, now: PollTestSupport.now)
            .canonicalized()
    }

    static func intent(_ plan: MovieNightPollFinalizationPlan,
        fixture f: CompletionWorkflowFixture
    ) async throws -> MovieNightLocalPersistence.FinalizationReceipt {
        try await f.local.commitFinalizationIntent(plan,
            activationID: f.movies.ratingWriteContext.activationID,
            profileActivationID: f.users.groupActivationID,
            permit: MovieNightCompletionPermit())
    }

    static func claim(_ plan: MovieNightPollFinalizationPlan,
        fixture f: CompletionWorkflowFixture
    ) async throws -> MovieNightLocalPersistence.FinalizationReceipt {
        let claimed = try plan.claimedPoll
        return try await f.local.acceptFinalizationClaim(plan, poll: claimed,
            permit: MovieNightCompletionPermit())
    }

    static func vote(_ poll: MovieNightPoll, fixture f: CompletionWorkflowFixture,
        options: [UUID]
    ) async throws {
        let command = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil,
            memberID: f.member.id, favoriteOptionIDs: options, now: PollTestSupport.now)
        let result = await f.nights.performPoll(command, authority: f.planningAuthority(),
            now: PollTestSupport.now)
        #expect(result == .confirmed(command.id))
    }
}
