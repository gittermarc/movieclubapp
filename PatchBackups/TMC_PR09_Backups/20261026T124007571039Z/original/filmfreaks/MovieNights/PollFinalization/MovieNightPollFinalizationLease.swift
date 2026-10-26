import Combine
import Foundation

/// A source changing and returning to the same bytes does not revive an action.
@MainActor
final class MovieNightPollFinalizationLease {
    private let plan: MovieNightPollFinalizationPlan
    private let permit: MovieNightCompletionPermit
    private weak var nights: MovieNightStore?
    private var observations: [AnyCancellable] = []
    private var publishing = false
    private var targetWasSeen = false
    private(set) var isRetired = false

    init(plan: MovieNightPollFinalizationPlan, nights: MovieNightStore,
         permit: MovieNightCompletionPermit) throws {
        self.plan = plan; self.permit = permit; self.nights = nights
        guard matches(nights.pollsByGroup) else { throw MovieNightPollError.conflict }
        let target = nights.eventsByGroup[plan.groupID]?.first { $0.id == plan.resultEvent.id }
        if let target, target != plan.resultEvent { throw MovieNightPollFinalizationCloudError.targetConflict }
        targetWasSeen = target != nil
        observations.append(nights.$pollsByGroup.dropFirst().sink { [weak self] groups in
            guard let self, !self.publishing else { return }
            if !self.matches(groups) { self.isRetired = true; self.permit.invalidate() }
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
            if targets.count > 1 || targets.first.map({ $0 != plan.resultEvent }) == true ||
                (self.targetWasSeen && targets.isEmpty) {
                self.isRetired = true; self.permit.invalidate()
            }
            if !targets.isEmpty { self.targetWasSeen = true }
        })
    }

    func publish(_ body: () -> Void) {
        publishing = true
        defer { publishing = false }
        body()
        if nights?.eventsByGroup[plan.groupID]?.contains(where: { $0.id == plan.resultEvent.id }) == true {
            targetWasSeen = true
        }
    }

    private func matches(_ groups: [String: [MovieNightPoll]]) -> Bool {
        let values = (groups[plan.groupID] ?? []).filter { $0.id == plan.pollID }
        guard values.count == 1, let poll = values.first else { return false }
        return poll == plan.baseline || (try? poll.finalizationPlan()) == plan
    }
}
