internal import SwiftUI

extension MovieSearchView {
    func appear() {
        isVisible = true
        viewModel.contextProvider = { collection.currentContext }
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

    func requestDiscovery(force: Bool = false) {
        guard isVisible, scenePhase == .active else { return }
        let context = collection.currentContext
        Task { @MainActor in
            guard isVisible, accepts(context) else { return }
            await loadDiscoveryIfNeeded(force: force)
        }
    }
}
