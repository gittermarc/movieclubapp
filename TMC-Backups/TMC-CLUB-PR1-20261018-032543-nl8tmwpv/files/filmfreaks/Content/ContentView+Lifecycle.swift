//
//  ContentView+Lifecycle.swift
//  filmfreaks
//
//  Extracted from ContentView to keep trigger and lifecycle wiring out of the main view file.
//

internal import SwiftUI

extension ContentView {

    // MARK: - Lifecycle / Trigger Wiring

    func applyingLifecycleObservers<Root: View>(to root: Root) -> some View {
        root
            .onAppear {
                handleInitialAppearance()
            }
            .onChange(of: movieStore.movies) { _, _ in
                handleMovieLibraryChanged()
            }
            .onChange(of: movieStore.backlogMovies) { _, _ in
                handleBacklogLibraryChanged()
            }
            .onReceive(movieNightStore.$activityByGroup) { _ in
                handleMovieNightActivityChanged()
            }
            .onChange(of: watchedSearchText) { _, _ in
                handleMovieItemsInputsChanged()
            }
            .onChange(of: backlogSearchText) { _, _ in
                handleMovieItemsInputsChanged()
            }
            .onChange(of: filterByUser) { _, _ in
                handleMovieItemsInputsChanged()
            }
            .onChange(of: personalRatingFilter) { _, _ in handleMovieItemsInputsChanged() }
            .onChange(of: userStore.selectedUser) { _, _ in handleMovieItemsInputsChanged() }
            .onChange(of: userStore.users) { _, _ in handleMovieItemsInputsChanged() }
            .onChange(of: userStore.currentGroupId) { _, _ in handleMovieItemsInputsChanged() }
            .onChange(of: watchedSort) { _, _ in
                handleMovieItemsInputsChanged()
            }
            .onChange(of: backlogSort) { _, _ in
                handleMovieItemsInputsChanged()
            }
            .onChange(of: displaySettings.ratingDisplayMode) { _, _ in
                handleRatingDisplayModeChanged()
            }
            .onChange(of: displaySettings.showTMDbRatingsInLists) { _, _ in
                handleRatingSourceVisibilityChanged()
            }
            .onChange(of: movieStore.ratingWriteContext) { _, _ in
                handleCurrentGroupChanged()
            }
            .onChange(of: movieStore.currentGroupName) { _, _ in
                handleOnboardingInputsChanged()
            }
            .onChange(of: movieStore.movies.count) { _, _ in
                handleOnboardingInputsChanged()
            }
            .onChange(of: movieStore.backlogMovies.count) { _, _ in
                handleOnboardingInputsChanged()
            }
            .onChange(of: userStore.users.count) { _, _ in
                handleOnboardingInputsChanged()
            }
            .onReceive(NotificationCenter.default.publisher(for: .pushDeepLinkRequested)) { note in
                handlePushDeepLink(note.userInfo)
            }
    }

    // MARK: - Trigger Handlers

    func handleInitialAppearance() {
        if !hasSeenQuickStart {
            route = .quickStart
        }
        updateOnboardingCompletionFlag()
        scheduleMovieItemsRefresh()
        scheduleActivityPreviewRefresh()
    }

    func handleMovieLibraryChanged() {
        scheduleMovieItemsRefresh()
        scheduleActivityPreviewRefresh()
    }

    func handleBacklogLibraryChanged() {
        scheduleMovieItemsRefresh()
        scheduleActivityPreviewRefresh()
    }

    func handleMovieNightActivityChanged() {
        scheduleActivityPreviewRefresh()
    }

    func handleMovieItemsInputsChanged() {
        scheduleMovieItemsRefresh()
    }

    func handleRatingDisplayModeChanged() {
        scheduleMovieItemsRefresh()
        scheduleActivityPreviewRefresh()
    }

    func handleRatingSourceVisibilityChanged() {
        scheduleMovieItemsRefresh()
    }

    func handleCurrentGroupChanged() {
        personalRatingFilter = .all
        scheduleMovieItemsRefresh()
        updateOnboardingCompletionFlag()
        scheduleActivityPreviewRefresh()
    }

    func handleOnboardingInputsChanged() {
        updateOnboardingCompletionFlag()
    }

    private func scheduleMovieItemsRefresh() {
        // Capture after published changes have been applied. The model starts
        // its cancellable detached computation; no list filtering runs here.
        updateMovieItemsModel()
    }

    private func scheduleActivityPreviewRefresh() {
        let coordinator = activityPreviewRefreshCoordinator
        let model = activityPreviewModel
        let watchedMovies = movieStore.movies
        let backlogMovies = movieStore.backlogMovies
        let movieNightEvents = currentGroupId.isEmpty
            ? []
            : (movieNightStore.activityByGroup[currentGroupId] ?? [])
        let ratingDisplayMode = displaySettings.ratingDisplayMode

        coordinator.triggerRefresh(debounceSeconds: 0) {
            model.update(
                watchedMovies: watchedMovies,
                backlogMovies: backlogMovies,
                movieNightEvents: movieNightEvents,
                ratingDisplayMode: ratingDisplayMode
            )
        }
    }
}
