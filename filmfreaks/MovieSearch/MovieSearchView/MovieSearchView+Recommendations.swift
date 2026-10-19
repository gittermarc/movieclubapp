internal import SwiftUI

extension MovieSearchView {

    func loadDiscoveryIfNeeded(force: Bool = false, kind: MovieDiscoveryShelfKind? = nil) async {
        let input = liveDiscoveryInput
        await viewModel.loadDiscoveryIfNeeded(
            query: query,
            isSearchFieldFocused: isSearchFieldFocused,
            localWatchedKeys: viewModel.watchedKeys,
            localBacklogKeys: viewModel.backlogKeys,
            regionCode: input.regionCode,
            preferredProviderIDs: input.providerIDs,
            force: force, kind: kind
        )
    }

    func loadRecommendationsIfNeeded(force: Bool = false) async {
        await loadDiscoveryIfNeeded(force: force)
    }

    var liveDiscoveryInput: MovieSearchDiscoveryInput { collection.liveDiscoveryInput }

}
