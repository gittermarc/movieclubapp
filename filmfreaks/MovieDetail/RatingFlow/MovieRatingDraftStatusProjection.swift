import Foundation
import Combine

/// A detail-only read projection. It never owns an editable draft or submits data.
/// Lists deliberately do not instantiate it or read draft files per row.
@MainActor
final class MovieRatingDraftStatusProjection: ObservableObject {
    @Published private(set) var hasDraft = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var baselineRatingID: UUID?
    @Published private(set) var context: RatingDraftEditorContext?
    private let store: RatingDraftStore
    private var generation = UUID()

    init(store: RatingDraftStore? = nil) { self.store = store ?? .shared }

    func refresh(context: RatingDraftEditorContext?) async {
        let generation = UUID()
        self.generation = generation
        self.context = context
        hasDraft = false
        errorMessage = nil
        baselineRatingID = nil
        guard let context else { return }
        do {
            let draft = try await store.load(key: context.key)
            guard self.generation == generation else { return }
            hasDraft = draft != nil
            baselineRatingID = draft?.baseline?.id
            errorMessage = store.errorMessage(key: context.key)
        } catch {
            guard self.generation == generation else { return }
            errorMessage = "Entwurf konnte nicht geladen werden: \(error.localizedDescription)"
        }
    }
}
