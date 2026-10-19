import Foundation
internal import SwiftUI

/// Selection keeps the detail host alive; column feedback describes what is visible.
/// A retained selection must never itself issue another presentation request.
extension AppShellState {
    var isMovieCollectionPresented: Bool {
        movieSelection == nil || movieCompactColumn != .detail
    }

    func movieCompactColumnBinding(context capturedContext: MovieRatingWriteContext)
        -> Binding<NavigationSplitViewColumn> {
        let revision = movieNavigationRevision
        return Binding(
            get: {
                guard self.context == capturedContext, self.movieSelection != nil else { return .sidebar }
                return self.movieCompactColumn
            },
            set: { column in
                guard self.context == capturedContext,
                      self.movieNavigationRevision == revision,
                      column == .sidebar || column == .detail else { return }
                let next: NavigationSplitViewColumn = self.movieSelection == nil ? .sidebar : column
                guard self.movieCompactColumn != next else { return }
                // Native Back/collapse feedback changes presentation, not film identity.
                self.movieCompactColumn = next
            }
        )
    }

    func showMovie(_ selection: AppMovieSelection) {
        guard selection.context == context else { return }
        movieNavigationRevision = UUID()
        moviesPath = [selection]
        // Explicitly opening the same retained film must also present it again.
        movieCompactColumn = .detail
    }

    func resetMovieNavigation() {
        movieNavigationRevision = UUID()
        moviesPath.removeAll()
        movieCompactColumn = .sidebar
    }

    @discardableResult
    func returnToMovieCollection(from selection: AppMovieSelection, revision: UUID) -> Bool {
        guard selection.context == context, movieSelection == selection,
              movieNavigationRevision == revision else { return false }
        resetMovieNavigation()
        return true
    }
}
