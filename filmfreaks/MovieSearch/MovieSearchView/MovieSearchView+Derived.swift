import Foundation
internal import SwiftUI

extension MovieSearchView {

    // MARK: - Derived

    var canLoadMore: Bool {
        viewModel.canLoadMore(query: query)
    }

    func updateResultsModel() {
        resultsModel.update(results: viewModel.results, selectedSort: selectedSort)
    }

    var shouldShowDiscovery: Bool {
        viewModel.shouldShowDiscovery(query: query, isSearchFieldFocused: isSearchFieldFocused)
    }

    var shouldShowRecommendations: Bool {
        shouldShowDiscovery
    }

    var errorMessage: String? {
        guard query.trimmingCharacters(in: .whitespacesAndNewlines) == viewModel.submittedSearchQuery else {
            return nil
        }
        return viewModel.errorMessage
    }
}
