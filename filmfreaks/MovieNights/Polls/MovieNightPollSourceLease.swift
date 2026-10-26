import Combine
import Foundation

/// Original displayed values remain a capability only until their first change.
/// A remove/reinsert round trip cannot revive an action suspended at admission.
@MainActor
final class MovieNightPollSourceLease {
    private let command: MovieNightPollCommand
    private let permit: MovieNightCompletionPermit
    private let movies: MovieStore?
    private let accepted: Bool
    private var observations: [AnyCancellable] = []
    private var publishing = false
    private(set) var isRetired = false

    init(command: MovieNightPollCommand, nights: MovieNightStore, movies: MovieStore? = nil,
         permit: MovieNightCompletionPermit, accepted: Bool) throws {
        self.command = command
        self.permit = permit
        self.movies = movies
        self.accepted = accepted
        guard !accepted else { return }
        guard matchesPolls(nights.pollsByGroup), matchesBallots(nights.pollBallotsByGroup),
              matchesFilmEvent(nights.eventsByGroup),
              matchesFilmCandidates(backlog: movies?.backlogMovies, watched: movies?.movies) else {
            throw MovieNightPollError.conflict
        }
        observations.append(nights.$pollsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.publishing else { return }
            if !self.matchesPolls(groups) { self.retire() }
        })
        observations.append(nights.$pollBallotsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.publishing else { return }
            if !self.matchesBallots(groups) { self.retire() }
        })
        if command.filmEventID != nil {
            observations.append(nights.$eventsByGroup.dropFirst().sink { [weak self] groups in
                guard let self else { return }
                if !self.matchesFilmEvent(groups) { self.retire() }
            })
        }
        if command.createsPoll, command.filmEventID != nil, let movies {
            observations.append(movies.$backlogMovies.dropFirst().sink { [weak self, weak movies] values in
                guard let self else { return }
                if !self.matchesFilmCandidates(backlog: values, watched: movies?.movies) { self.retire() }
            })
            observations.append(movies.$movies.dropFirst().sink { [weak self, weak movies] values in
                guard let self else { return }
                if !self.matchesFilmCandidates(backlog: movies?.backlogMovies, watched: values) { self.retire() }
            })
        }
    }

    func publish(_ body: () -> Void) {
        publishing = true
        defer { publishing = false }
        body()
    }

    var isCurrent: Bool {
        !isRetired && (accepted || matchesFilmCandidates(backlog: movies?.backlogMovies, watched: movies?.movies))
    }

    private func retire() { isRetired = true; permit.invalidate() }

    private func matchesPolls(_ groups: [String: [MovieNightPoll]]) -> Bool {
        let matches = (groups[command.groupID] ?? []).filter { $0.id == command.pollID }
        switch command.mutation {
        case .create: return matches.isEmpty
        case .update(let baseline, _): return matches.count == 1 && matches.first == baseline
        case .ballot(let poll, _, _):
            guard matches.count == 1, let current = matches.first else { return false }
            return (try? current.acceptsBallotBaseline(poll)) == true
        }
    }

    private func matchesBallots(_ groups: [String: [MovieNightPollBallot]]) -> Bool {
        guard case .ballot(_, let baseline, let replacement) = command.mutation else { return true }
        let matches = (groups[command.groupID] ?? []).filter {
            $0.pollID == command.pollID && $0.memberID == replacement.memberID
        }
        return matches.count <= 1 && matches.first == baseline
    }

    private func matchesFilmEvent(_ groups: [String: [MovieNightEvent]]) -> Bool {
        guard let eventID = command.filmEventID else { return true }
        let matches = (groups[command.groupID] ?? []).filter { $0.id == eventID }
        guard matches.count == 1 else { return false }
        return (try? MovieNightFilmPollEventEligibility.validate(command.targetPoll, event: matches.first,
            actorID: command.targetPoll.creatorID, creating: command.createsPoll)) != nil
    }

    private func matchesFilmCandidates(backlog: [Movie]?, watched: [Movie]?) -> Bool {
        guard command.createsPoll, let content = try? command.targetPoll.filmContent() else { return true }
        guard let movies, let backlog, let watched, !movies.isRepairingMovieCache,
              movies.ratingWriteContext.groupId == command.groupID,
              (try? movies.requireReadableMovieCache(groupId: command.groupID)) != nil else { return false }
        let choices = MovieNightFilmPollCandidates(groupID: command.groupID,
            backlogMovies: backlog, watchedMovies: watched)
        let currentRefs = Dictionary(uniqueKeysWithValues: choices.eligibleRefs.map { ($0.movieId, $0) })
        return content.options.allSatisfy { currentRefs[$0.movieRef.movieId] == $0.movieRef }
    }
}
