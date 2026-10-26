import Combine
import Foundation

/// A single dialog consumer. Public catalog facts may be reused; a completed
/// task never restores an old dialog's region or activation rights.
@MainActor
final class MovieSelectionCatalogModel: ObservableObject {
    @Published private(set) var providers: [TMDbWatchProvider] = []
    @Published private(set) var isLoading = false
    @Published private(set) var failure: MoviePlanningEnrichmentFailure?
    @Published private(set) var didLoad = false
    private var regionCode: String?
    private var generation = UUID()
    private var consumerID: UUID?
    private var service: MoviePlanningEnrichmentService?

    func load(regionCode: String, service: MoviePlanningEnrichmentService?,
              isCurrent: @escaping @MainActor () -> Bool) async {
        cancel()
        if self.regionCode != regionCode {
            providers = []
            didLoad = false
            self.regionCode = regionCode
        }
        guard let service, isCurrent() else {
            failure = .init(kind: .unavailable, retryAfter: nil)
            return
        }
        let token = generation
        let consumer = UUID()
        consumerID = consumer
        self.service = service
        isLoading = true
        failure = nil
        do {
            let values = try await service.providerCatalog(regionCode: regionCode, consumerID: consumer)
            guard generation == token else { return }
            guard !Task.isCancelled, isCurrent() else {
                isLoading = false
                consumerID = nil
                return
            }
            providers = WatchProviderPreferencesPresentation.sortedCatalog(values)
            didLoad = true
            isLoading = false
            consumerID = nil
        } catch {
            guard generation == token else { return }
            guard !Task.isCancelled, isCurrent() else {
                isLoading = false
                consumerID = nil
                return
            }
            failure = .classify(error, now: Date())
            isLoading = false
            consumerID = nil
        }
    }

    func cancel() {
        generation = UUID()
        if let consumerID, let service { Task { await service.cancel(consumerID: consumerID) } }
        consumerID = nil
        isLoading = false
    }
}
