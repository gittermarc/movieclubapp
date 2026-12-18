import Combine
import Foundation

/// One view owns the choice and at most one current calculation.
/// A task never owns the authority or mutates a draft.
@MainActor
final class MovieNightRecommendationSession: ObservableObject {
    typealias Calculation = @Sendable (MovieNightRecommendationInput) async -> MovieNightRecommendationResult

    @Published var isEnabled = false {
        didSet { if oldValue != isEnabled { stop() } }
    }
    @Published private(set) var isLoading = false
    @Published private(set) var revision: UInt64 = 0
    private let calculate: Calculation
    private var task: Task<Void, Never>?
    private var requested: MovieNightRecommendationRequest.Key?
    private var applied: MovieNightRecommendationResult?

    init(calculate: @escaping Calculation = { $0.calculate() }) {
        self.calculate = calculate
    }

    func result(for request: MovieNightRecommendationRequest) -> MovieNightRecommendationResult? {
        guard isEnabled, !isLoading, request.input != nil, requested == request.key else { return nil }
        return applied
    }

    func update(_ request: MovieNightRecommendationRequest,
                current: @escaping @MainActor () -> MovieNightRecommendationRequest) {
        guard isEnabled, let input = request.input else {
            if requested != nil { stop() }
            return
        }
        guard requested != request.key else { return }
        stop()
        let generation = revision
        let key = request.key
        requested = key
        isLoading = true
        let calculate = self.calculate
        task = Task { [weak self] in
            guard !Task.isCancelled else { return }
            let work = Task.detached(priority: .userInitiated) { await calculate(input) }
            let result = await withTaskCancellationHandler(operation: { await work.value },
                                                           onCancel: { work.cancel() })
            guard !Task.isCancelled, let self, self.isEnabled, self.revision == generation else { return }
            // Re-read the original host, including current provider freshness.
            guard current().key == key else { self.stop(); return }
            self.applied = result
            self.revision &+= 1
            self.task = nil
            self.isLoading = false
        }
    }

    func stop() {
        revision &+= 1
        task?.cancel()
        task = nil
        requested = nil
        applied = nil
        if isLoading { isLoading = false }
    }
}
