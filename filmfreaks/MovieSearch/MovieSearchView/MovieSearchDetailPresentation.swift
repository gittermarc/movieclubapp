import Combine
import Foundation

struct MovieSearchDetailDestination: Identifiable {
    let id = UUID()
    let result: TMDbMovieResult
    let context: MovieSearchActionContext
    let focusRecommendations: Bool
    let coordinator: MovieMetadataLoadCoordinator?
    let isCardCurrent: (@MainActor () -> Bool)?
}

/// One owner per search host. The sheet, its actions and pending metadata
/// loads all consult the same live identity, even on the first render.
@MainActor
final class MovieSearchDetailPresentation: ObservableObject {
    @Published var destination: MovieSearchDetailDestination?

    func open(_ result: TMDbMovieResult, context: MovieSearchActionContext,
              focusRecommendations: Bool, makeCoordinator: (@MainActor () -> MovieMetadataLoadCoordinator)?,
              isCardCurrent: (@MainActor () -> Bool)? = nil) {
        guard destination == nil, isCardCurrent?() != false else { return }
        destination = MovieSearchDetailDestination(
            result: result, context: context, focusRecommendations: focusRecommendations,
            coordinator: makeCoordinator?(), isCardCurrent: isCardCurrent
        )
    }

    func validity(for id: UUID) -> @MainActor () -> Bool {
        { [weak self] in
            guard let active = self?.destination, active.id == id else { return false }
            return active.isCardCurrent?() ?? true
        }
    }
}
