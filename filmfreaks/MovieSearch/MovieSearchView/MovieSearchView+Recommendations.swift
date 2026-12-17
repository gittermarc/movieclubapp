internal import SwiftUI

extension MovieSearchView {

    func loadDiscoveryIfNeeded(force: Bool = false, kind: MovieDiscoveryShelfKind? = nil) async {
        await viewModel.loadBoundDiscoveryIfNeeded(isSearchFieldFocused: isSearchFieldFocused,
                                                  force: force, kind: kind)
    }

    func loadRecommendationsIfNeeded(force: Bool = false) async {
        await loadDiscoveryIfNeeded(force: force)
    }

}
