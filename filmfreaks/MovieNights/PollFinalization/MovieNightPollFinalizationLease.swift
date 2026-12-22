import Combine
import Foundation

/// A source changing and returning to the same bytes does not revive an action.
@MainActor
final class MovieNightPollFinalizationLease {
    private let plan: MovieNightPollFinalizationPlan
    private let permit: MovieNightCompletionPermit
    private weak var nights: MovieNightStore?
    private weak var movies: MovieStore?
    private var observations: [AnyCancellable] = []
    private var publishing = false
    private var targetWasSeen = false
    private var hasBoundClaim = false
    private var admittedConflictTarget: MovieNightEvent?
    private(set) var isRetired = false

    init(plan: MovieNightPollFinalizationPlan, nights: MovieNightStore,
         permit: MovieNightCompletionPermit, movies: MovieStore? = nil) throws {
        self.plan = plan; self.permit = permit; self.nights = nights; self.movies = movies
        guard matches(nights.pollsByGroup) else { throw MovieNightPollError.conflict }
        let target = nights.eventsByGroup[plan.groupID]?.first { $0.id == plan.resultEvent.id }
        let poll = nights.pollsByGroup[plan.groupID]?.first { $0.id == plan.pollID }
        hasBoundClaim = (try? poll?.finalizationPlan()) == plan
        if plan.isFilm {
            if hasBoundClaim {
                // Existing durable claims remain readable when their target
                // conflicts. Only a later explicit baseline can permit a patch.
                admittedConflictTarget = target
            } else {
                guard let target else { throw MovieNightPollFinalizationCloudError.targetConflict }
                try plan.validateTargetBaseline(target)
                guard let movies, filmSourceIsAvailable(backlog: movies.backlogMovies, watched: movies.movies) else {
                    throw MovieNightPollFinalizationCloudError.sourceConflict
                }
                guard filmBallotsMatch(nights.pollBallotsByGroup) else { throw MovieNightPollError.conflict }
            }
        } else if let target, target != plan.resultEvent {
            throw MovieNightPollFinalizationCloudError.targetConflict
        }
        targetWasSeen = target != nil
        observations.append(nights.$pollsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.publishing else { return }
            if !self.matches(groups) { self.isRetired = true; self.permit.invalidate() }
            if let poll = groups[plan.groupID]?.first(where: { $0.id == plan.pollID }),
               (try? poll.finalizationPlan()) == plan { self.hasBoundClaim = true }
        })
        observations.append(nights.$pollBallotsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.publishing, !self.hasBoundClaim else { return }
            let unchanged = plan.isFilm ? self.filmBallotsMatch(groups)
                : plan.matchesReviewedDateVotes(groups[plan.groupID] ?? [])
            if !unchanged { self.isRetired = true; self.permit.invalidate() }
        })
        observations.append(nights.$pollFinalizations.dropFirst().sink { [weak self] records in
            guard let self, !self.publishing else { return }
            if records.contains(where: { $0.groupID == plan.groupID && $0.pollID == plan.pollID &&
                ((!$0.isRetired && $0.plan != plan) || ($0.plan == plan && ($0.targetRemoved || $0.isRetired))) }) {
                self.isRetired = true; self.permit.invalidate()
            }
        })
        observations.append(nights.$eventsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.publishing else { return }
            let targets = (groups[plan.groupID] ?? []).filter { $0.id == plan.resultEvent.id }
            if targets.count > 1 || targets.first.map({ !self.targetIsAdmitted($0) }) == true ||
                (self.targetWasSeen && targets.isEmpty) {
                self.isRetired = true; self.permit.invalidate()
            }
            if !targets.isEmpty { self.targetWasSeen = true }
        })
        if plan.isFilm, let movies {
            observations.append(movies.$backlogMovies.dropFirst().sink { [weak self] values in
                guard let self, !self.publishing else { return }
                if !self.filmSourceIsAvailable(backlog: values, watched: movies.movies) {
                    self.isRetired = true; self.permit.invalidate()
                }
            })
            observations.append(movies.$movies.dropFirst().sink { [weak self] values in
                guard let self, !self.publishing else { return }
                if !self.filmSourceIsAvailable(backlog: movies.backlogMovies, watched: values) {
                    self.isRetired = true; self.permit.invalidate()
                }
            })
        }
    }

    func publish(_ body: () -> Void) {
        publishing = true
        defer { publishing = false }
        body()
        if let poll = nights?.pollsByGroup[plan.groupID]?.first(where: { $0.id == plan.pollID }),
           (try? poll.finalizationPlan()) == plan { hasBoundClaim = true }
        if nights?.eventsByGroup[plan.groupID]?.contains(where: { $0.id == plan.resultEvent.id }) == true {
            targetWasSeen = true
        }
    }

    private func matches(_ groups: [String: [MovieNightPoll]]) -> Bool {
        let values = (groups[plan.groupID] ?? []).filter { $0.id == plan.pollID }
        guard values.count == 1, let poll = values.first else { return false }
        return poll == plan.baseline || (try? poll.finalizationPlan()) == plan
    }

    private func targetIsAdmitted(_ event: MovieNightEvent) -> Bool {
        guard plan.isFilm else { return event == plan.resultEvent }
        if event == admittedConflictTarget { return true }
        if (try? plan.hasAppliedProof(event)) == true { return true }
        if let captured = admittedConflictTarget {
            let capturedBaseline = MovieNightFilmPollApplication(eventBaseline: captured,
                authorizedAt: plan.requestedAt, actorID: plan.actorID)
            // This only bounds the consumer to what it actually observed. It
            // does not authorize a patch or revive the original stale form.
            do { try plan.validateTargetBaseline(event, application: capturedBaseline); return true }
            catch { return false }
        }
        let poll = nights?.pollsByGroup[plan.groupID]?.first { $0.id == plan.pollID }
        let application = (try? poll?.finalizationFilmApplications())?.last
        do { try plan.validateTargetBaseline(event, application: application); return true }
        catch { return false }
    }

    private func filmSourceIsAvailable(backlog: [Movie], watched: [Movie]) -> Bool {
        if let event = nights?.eventsByGroup[plan.groupID]?.first(where: { $0.id == plan.resultEvent.id }),
           (try? plan.hasAppliedProof(event)) == true { return true }
        guard let decision = plan.filmDecision else { return false }
        let candidates = MovieNightFilmPollCandidates(groupID: plan.groupID,
            backlogMovies: backlog, watchedMovies: watched)
        if !hasBoundClaim {
            return decision.evaluation.options.allSatisfy {
                candidates.availability(movieID: $0.option.movieRef.movieId) == $0.availability
            }
        }
        return candidates.eligibleMovieIDs.contains(decision.selectedMovie.movieId)
    }

    private func filmBallotsMatch(_ groups: [String: [MovieNightPollBallot]]) -> Bool {
        guard !hasBoundClaim else { return true }
        guard let decision = plan.filmDecision, let movies else { return false }
        let candidates = MovieNightFilmPollCandidates(groupID: plan.groupID,
            backlogMovies: movies.backlogMovies, watchedMovies: movies.movies)
        let ballots = (groups[plan.groupID] ?? []).filter { $0.pollID == plan.pollID }
        let actual = try? MovieNightFilmPollEvaluation.project(poll: plan.baseline, ballots: ballots,
            currentMemberIDs: Set(plan.memberIDs), ownMemberID: plan.actorID, candidates: candidates)
        return actual == decision.evaluation
    }
}
