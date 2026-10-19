import Foundation
import Combine

/// Only this child publishes optional changes. The numerical StatsSnapshot
/// stays unchanged after its local publication.
@MainActor
final class StatsActorsModel: ObservableObject {
    @Published private(set) var presentation = StatsActorsPresentation.empty

    private var inputs: StatsViewModel.Inputs?
    private var generation = 0
    private var isCurrent: @MainActor () -> Bool = { false }
    private var pending: (actors: [ActorEntry], popularity: [Int: Double])?
    private var isVisible = false
    private var isExpanded = false
    private var isShowingDetails = false

    func prepare(inputs: StatsViewModel.Inputs, generation: Int,
                 isCurrent: @escaping @MainActor () -> Bool) {
        self.inputs = inputs
        self.generation = generation
        self.isCurrent = isCurrent
        pending = nil
        presentation = .empty
    }

    func value(for inputs: StatsViewModel.Inputs) -> StatsActorsPresentation {
        self.inputs == inputs && isCurrent() ? presentation : .empty
    }

    func publishLocal(_ actors: [ActorEntry], popularity: [Int: Double], generation: Int) {
        guard accepts(generation) else { return }
        presentation = StatsActorsPresentation(actors: actors, popularity: popularity)
    }

    func beginLoading(generation: Int) {
        guard accepts(generation) else { return }
        presentation.phase = .loading
    }

    func complete(_ actors: [ActorEntry], popularity: [Int: Double],
                  outcome: StatsPopularityClient.Outcome, generation: Int) {
        guard accepts(generation) else { return }
        var next = presentation
        next.phase = outcome == .available ? .complete : .unavailable
        if presentation.actors.map(\.personId) != actors.map(\.personId), protectsInteraction {
            pending = (actors, popularity)
            next.hasPendingOrder = true
        } else {
            pending = nil
            next.actors = actors
            next.popularity = popularity
            next.hasPendingOrder = false
        }
        presentation = next
    }

    func finishLoading(generation: Int) {
        // Cleanup belongs only to its own generation. Invalid data stays hidden
        // by value(for:); an older defer can never clear a newer loading flag.
        guard self.generation == generation, presentation.phase == .loading else { return }
        presentation.phase = .local
    }

    func setVisibility(_ visible: Bool, for inputs: StatsViewModel.Inputs) {
        guard self.inputs == inputs else { return }
        isVisible = visible
        applyWhenUnobserved()
    }

    func setInteraction(expanded: Bool, showingDetails: Bool, for inputs: StatsViewModel.Inputs) {
        guard self.inputs == inputs else { return }
        isExpanded = expanded
        isShowingDetails = showingDetails
        applyWhenUnobserved()
    }

    func applyPendingOrder(for inputs: StatsViewModel.Inputs) {
        guard self.inputs == inputs, isCurrent(), let pending else { return }
        var next = presentation
        next.actors = pending.actors
        next.popularity = pending.popularity
        next.hasPendingOrder = false
        self.pending = nil
        presentation = next
    }

    private var protectsInteraction: Bool { isVisible || isExpanded || isShowingDetails }
    private func accepts(_ generation: Int) -> Bool { self.generation == generation && isCurrent() }
    private func applyWhenUnobserved() {
        guard !protectsInteraction, let inputs else { return }
        applyPendingOrder(for: inputs)
    }
}
