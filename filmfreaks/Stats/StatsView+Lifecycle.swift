//
//  StatsView+Lifecycle.swift
//  filmfreaks
//
//  Centralized refresh and lightweight UI side effects for StatsView.
//

import Foundation

extension StatsView {

    var currentUsers: [User] {
        StatsViewModel.contextualUsers(
            userStore.users, userGroupId: userStore.currentGroupId,
            context: movieStore.ratingWriteContext
        )
    }

    var statsRefreshInputs: StatsViewModel.Inputs {
        StatsViewModel.Inputs(
            movies: movieStore.movies,
            users: currentUsers,
            ratingDisplayMode: displaySettings.ratingDisplayMode,
            selectedRange: selectedRange,
            selectedLocationFilter: currentLocationFilter,
            context: movieStore.ratingWriteContext
        )
    }

    func refreshStatsSnapshot() {
        let context = movieStore.ratingWriteContext
        viewModel.update(statsRefreshInputs, contextIsCurrent: {
            movieStore.ratingWriteContext == context
        })
    }

    func resetGroupSelections() {
        guard selectionContext != movieStore.ratingWriteContext else { return }
        selectionContext = movieStore.ratingWriteContext
        selectedLocationFilter = nil
        selectedDrilldown = nil
        selectedGenreDrilldown = nil
        showingActorSheet = false
        personDetails.clear()
        showAllActors = false
        actorsDisclosureExpanded = false
    }

    func presentDrilldown(_ selection: StatsDrilldown, context: MovieRatingWriteContext) {
        guard movieStore.ratingWriteContext == context,
              viewModel.snapshotContext == context else { return }
        selectedDrilldown = StatsScopedSelection(value: selection, context: context)
    }

    func handleActorsDisclosureExpandedChange() {
        if !actorsDisclosureExpanded {
            showAllActors = false
        }
    }
}
