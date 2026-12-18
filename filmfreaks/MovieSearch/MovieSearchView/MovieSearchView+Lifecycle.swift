internal import SwiftUI

extension MovieSearchView {
    func appear() {
        isVisible = true
        viewModel.discoverySceneIsActive = scenePhase == .active
        let focus = $isSearchFieldFocused
        let visibility = $isVisible
        viewModel.discoveryVisibilityProvider = { visibility.wrappedValue && !focus.wrappedValue }
        synchronizeCollection()
        updateResultsModel()
        viewModel.resume()
        requestDiscovery()
    }

    func synchronizeCollection() {
        if viewModel.bindDiscovery(to: collection, defaults: DataSafetyRuntime.defaults, feedback: feedback) {
            resetPresentations()
            updateResultsModel()
        }
    }

    func collectionChanged() {
        synchronizeCollection()
        requestDiscovery()
    }

    func resetPresentations() {
        detailPresentation.destination = nil
        showScanner = false
        scannerContext = nil
        showCandidatePicker = false
        candidateContext = nil
        scannerCandidates = []
        candidatePickerItems = []
        lastTappedScanText = nil
        scannerError = nil
        showScannerError = false
        isSearchFieldFocused = false
        toastID = UUID()
        showToast = false
        toastMessage = nil
    }

    func requestDiscovery(force: Bool = false, kind: MovieDiscoveryShelfKind? = nil) {
        guard isVisible, scenePhase == .active else { return }
        let context = collection.actionContext
        let generation = viewModel.perspectives.generation
        viewModel.setDiscoveryVisible(shouldShowDiscovery)
        guard shouldShowDiscovery else { return }
        Task { @MainActor in
            guard !Task.isCancelled, isVisible, scenePhase == .active, accepts(context.writeContext),
                  viewModel.discoverySceneIsActive, shouldShowDiscovery else { return }
            if kind == .personalizedRecommendations || (kind == nil && force) {
                guard accepts(context), generation == viewModel.perspectives.generation else { return }
            }
            await loadDiscoveryIfNeeded(force: force, kind: kind)
        }
    }
}
