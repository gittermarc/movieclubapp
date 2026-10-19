internal import SwiftUI

extension MovieSearchView {
    func appear() {
        isVisible = true
        let collection = collection
        viewModel.contextProvider = { collection.currentContext }
        viewModel.discoveryInputProvider = { collection.liveDiscoveryInput }
        let focus = $isSearchFieldFocused
        let visibility = $isVisible
        viewModel.discoveryVisibilityProvider = { visibility.wrappedValue && !focus.wrappedValue }
        synchronizeCollection()
        updateResultsModel()
        viewModel.resume()
        requestDiscovery()
    }

    func synchronizeCollection() {
        if viewModel.updateCollection(
            context: collection.currentContext,
            watched: collection.watched,
            backlog: collection.backlog
        ) {
            resetPresentations()
            updateResultsModel()
        }
    }

    func collectionChanged() {
        synchronizeCollection()
        requestDiscovery()
    }

    func resetPresentations() {
        detailDestination = nil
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
        let context = collection.currentContext
        let input = liveDiscoveryInput
        viewModel.setDiscoveryVisible(shouldShowDiscovery)
        Task { @MainActor in
            guard isVisible, scenePhase == .active, accepts(context), liveDiscoveryInput == input else { return }
            await loadDiscoveryIfNeeded(force: force, kind: kind)
        }
    }
}
