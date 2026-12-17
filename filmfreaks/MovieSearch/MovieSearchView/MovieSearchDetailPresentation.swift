import Combine
import Foundation

struct MovieSearchDetailDestination: Identifiable {
    let id = UUID()
    let result: TMDbMovieResult
    let context: MovieSearchActionContext
    let focusRecommendations: Bool
    let coordinator: MovieMetadataLoadCoordinator?
}

/// One owner per search host. The sheet, its actions and pending metadata
/// loads all consult the same live identity, even on the first render.
@MainActor
final class MovieSearchDetailPresentation: ObservableObject {
    @Published var destination: MovieSearchDetailDestination?

    func open(_ result: TMDbMovieResult, context: MovieSearchActionContext,
              focusRecommendations: Bool, makeCoordinator: (@MainActor () -> MovieMetadataLoadCoordinator)?) {
        guard destination == nil else { return }
        destination = MovieSearchDetailDestination(
            result: result, context: context, focusRecommendations: focusRecommendations,
            coordinator: makeCoordinator?()
        )
    }

    func validity(for id: UUID) -> @MainActor () -> Bool {
        { [weak self] in self?.destination?.id == id }
    }
}
