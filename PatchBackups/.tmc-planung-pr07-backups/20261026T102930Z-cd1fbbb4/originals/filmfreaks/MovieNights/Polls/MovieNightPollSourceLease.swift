import Combine
import Foundation

/// Original displayed values remain a capability only until their first change.
/// A remove/reinsert round trip cannot revive an action suspended at admission.
@MainActor
final class MovieNightPollSourceLease {
    private let command: MovieNightPollCommand
    private let permit: MovieNightCompletionPermit
    private var observations: [AnyCancellable] = []
    private var publishing = false
    private(set) var isRetired = false

    init(command: MovieNightPollCommand, nights: MovieNightStore,
         permit: MovieNightCompletionPermit, accepted: Bool) throws {
        self.command = command
        self.permit = permit
        guard !accepted else { return }
        guard matchesPolls(nights.pollsByGroup), matchesBallots(nights.pollBallotsByGroup) else {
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
    }

    func publish(_ body: () -> Void) {
        publishing = true
        defer { publishing = false }
        body()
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
}
