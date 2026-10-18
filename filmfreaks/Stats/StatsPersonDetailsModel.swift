import Foundation
import Combine

/// A person request belongs to both the selected person and one group activation.
@MainActor
final class StatsPersonDetailsModel: ObservableObject {
    typealias FetchDetails = @Sendable (Int) async throws -> TMDbPersonDetails

    @Published private(set) var actor: ActorEntry?
    @Published private(set) var details: TMDbPersonDetails?
    @Published private(set) var isLoading = false
    @Published private(set) var error: String?
    private(set) var context: MovieRatingWriteContext?

    private let fetchDetails: FetchDetails
    private var task: Task<Void, Never>?
    private var requestID = UUID()

    init(fetchDetails: FetchDetails? = nil) {
        self.fetchDetails = fetchDetails ?? { id in
            try await TMDbAPI.shared.fetchPersonDetails(id: id)
        }
    }

    func select(
        _ actor: ActorEntry,
        context: MovieRatingWriteContext,
        contextIsCurrent: @escaping @MainActor () -> Bool
    ) {
        clear()
        guard contextIsCurrent() else { return }
        self.context = context
        self.actor = actor
        isLoading = true
        let request = requestID
        let fetchDetails = fetchDetails
        task = Task { [weak self] in
            do {
                let details = try await fetchDetails(actor.personId)
                guard let self, !Task.isCancelled, self.requestID == request,
                      self.context == context, self.actor?.personId == actor.personId,
                      contextIsCurrent() else { return }
                self.details = details
                self.isLoading = false
            } catch {
                guard let self, !Task.isCancelled, self.requestID == request,
                      self.context == context, self.actor?.personId == actor.personId,
                      contextIsCurrent() else { return }
                self.error = "Fehler beim Laden der Personendaten."
                self.isLoading = false
            }
        }
    }

    func clear() {
        task?.cancel()
        task = nil
        requestID = UUID()
        context = nil
        actor = nil
        details = nil
        error = nil
        isLoading = false
    }
}
