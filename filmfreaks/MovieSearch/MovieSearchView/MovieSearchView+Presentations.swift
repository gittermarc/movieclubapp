internal import SwiftUI

extension MovieSearchView {
    func applyingPresentations<Content: View>(to content: Content) -> some View {
        content
            .onChange(of: detailPresentation.destination?.isCardCurrent?()) { _, valid in
                if valid == false, detailPresentation.destination?.isCardCurrent?() == false {
                    detailPresentation.destination = nil
                }
            }
            .sheet(item: $detailPresentation.destination) { destination in
                if accepts(destination.context), destination.isCardCurrent?() != false {
                    NavigationStack {
                        SearchResultDetailView(
                            result: destination.result,
                            collection: collection,
                            context: destination.context.writeContext,
                            actionContext: destination.context,
                            loadCoordinator: destination.coordinator,
                            focusRecommendations: destination.focusRecommendations,
                            isCurrentDestination: detailPresentation.validity(for: destination.id)
                        )
                        .id(destination.id)
                        .overlay(alignment: .topTrailing) {
                            #if DEBUG
                            AppShellUITestRecommendationLoadProbe()
                            #endif
                        }
                    }
                }
            }
            .sheet(isPresented: $showScanner) {
                if let context = scannerContext, accepts(context) {
                    MediaTitleScannerView(
                        onPickText: { scanned in
                            guard accepts(context) else { return }
                            lastTappedScanText = scanned
                            showScanner = false
                            let ranked = MovieTitleCandidateRanker.rank(recognized: scannerCandidates, tapped: scanned)
                            if let only = ranked.first, ranked.count == 1 {
                                query = only
                                startSearch(reset: true)
                            } else {
                                candidatePickerItems = ranked
                                candidateContext = context
                                showCandidatePicker = true
                            }
                        },
                        onCancel: {
                            guard accepts(context) else { return }
                            showScanner = false
                        },
                        onRecognizedTextsChanged: { texts in
                            guard accepts(context) else { return }
                            scannerCandidates = texts
                        }
                    )
                }
            }
            .sheet(isPresented: $showCandidatePicker) {
                if let context = candidateContext, accepts(context) {
                    MovieSearchCandidatePickerSheetView(
                        tappedText: lastTappedScanText, candidates: candidatePickerItems,
                        onSelectCandidate: { candidate in
                            guard accepts(context) else { return }
                            showCandidatePicker = false
                            query = candidate
                            startSearch(reset: true)
                        },
                        onManualEdit: { rawFallback in
                            guard accepts(context) else { return }
                            query = MovieTitleCandidateRanker.cleanup(rawFallback)
                            showCandidatePicker = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                guard accepts(context) else { return }
                                isSearchFieldFocused = true
                            }
                        },
                        onCancel: {
                            guard accepts(context) else { return }
                            showCandidatePicker = false
                        }
                    )
                }
            }
            .alert("Medium scannen", isPresented: $showScannerError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(scannerError ?? "Unbekannter Fehler.")
            }
            .overlay(alignment: .bottom) {
                if showToast, let toastMessage, viewModel.currentContext == collection.currentContext {
                    MovieSearchToastView(message: toastMessage)
                        .transition(accessibility.reduceMotion ? .identity : .move(edge: .bottom).combined(with: .opacity))
                        .padding(.horizontal, 12)
                        .padding(.bottom, keyboard.height + 16)
                        .animation(accessibility.reduceMotion ? nil : .easeOut(duration: keyboard.animationDuration),
                                   value: keyboard.height)
                        .allowsHitTesting(false)
                }
            }
    }
}
