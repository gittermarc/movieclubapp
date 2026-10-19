//
//  StatsView+Lifecycle.swift
//  filmfreaks
//
//  Centralized refresh and lightweight UI side effects for StatsView.
//

import Foundation
internal import SwiftUI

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
        let inputs = statsRefreshInputs
        let movies = movieStore
        let users = userStore
        let settings = displaySettings
        let range = $selectedRange
        let location = $selectedLocationFilter
        let selection = $selectionContext
        viewModel.update(inputs, contextIsCurrent: {
            movies.ratingWriteContext == inputs.context
        }, inputsAreCurrent: {
            let context = movies.ratingWriteContext
            let current = StatsViewModel.Inputs(movies: movies.movies,
                users: StatsViewModel.contextualUsers(users.users, userGroupId: users.currentGroupId, context: context),
                ratingDisplayMode: settings.ratingDisplayMode, selectedRange: range.wrappedValue,
                selectedLocationFilter: selection.wrappedValue == context ? location.wrappedValue : nil,
                context: context)
            return current == inputs
        })
    }

    func resetGroupSelections() {
        guard selectionContext != movieStore.ratingWriteContext else { return }
        presentation.contextDidChange(to: movieStore.ratingWriteContext)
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
        viewModel.actorsModel.setInteraction(expanded: actorsDisclosureExpanded,
            showingDetails: showingActorSheet, for: statsRefreshInputs)
        if !actorsDisclosureExpanded {
            showAllActors = false
        }
    }
}
