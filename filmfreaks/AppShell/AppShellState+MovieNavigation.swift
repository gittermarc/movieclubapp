import Foundation
internal import SwiftUI

/// Selection belongs to the window. Column feedback describes what is visible.
/// A retained selection must never itself issue another presentation request.
extension AppShellState {
    var isMovieCollectionPresented: Bool {
        movieSelection == nil || movieCompactColumn != .detail
    }

    /// Read the preferred column during body evaluation. Two consecutive
    /// split presentations must not both read the newest value from a live
    /// closure. Native writes still enter the activation-checked binding.
    func movieSplitColumnBinding(context: MovieRatingWriteContext)
        -> Binding<NavigationSplitViewColumn> {
        let feedback = movieCompactColumnBinding(context: context)
        let preferred = feedback.wrappedValue
        return Binding(
            get: { self.context == context ? preferred : .sidebar },
            set: { feedback.wrappedValue = $0 }
        )
    }

    /// A button in the library needs an actual destination in the split.
    /// A hidden compact detail can still be the selected film in a wide window.
    func movieSplitDestinationBinding(context: MovieRatingWriteContext,
                                      showsColumns: Bool) -> Binding<AppMovieSelection?> {
        let revision = movieNavigationRevision
        let selection = movieSelection
        let feedback = movieCompactColumnBinding(context: context)
        return Binding(
            get: {
                guard let selection, selection.isCurrent(in: context), self.context == context,
                      self.movieNavigationRevision == revision, self.movieSelection == selection,
                      showsColumns || !self.isMovieCollectionPresented else { return nil }
                return selection
            },
            set: { item in
                // Only a compact pop is presentation feedback. A new film
                // must enter through the shell's activation-checked handoff.
                guard item == nil, !showsColumns, let selection, self.movieSelection == selection else { return }
                feedback.wrappedValue = .sidebar
            }
        )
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
                guard self.selectedTab == .movies, self.context == capturedContext,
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
