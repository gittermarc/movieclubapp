internal import SwiftUI

private nonisolated struct RecommendationSectionAnchor: Hashable {
    let movieID: Int
}

extension SearchResultDetailView {
    var hasPresentedChild: Bool {
        metadataDetailResult != nil || selectedPerson != nil || isTrailerSafariShown || showWatchProvidersRegionPicker
    }

    func cancelRecommendationScroll() {
        guard recommendationFocus.target != nil else { return }
        recommendationFocus.cancelScroll()
    }

    private func closeDetail() {
        cancelRecommendationScroll()
        if isCurrentDestination() { dismiss() }
    }

    @ViewBuilder
    var detailScroll: some View {
        if recommendationFocus.target == result.id {
            ScrollViewReader { proxy in
                scrollContent(proxy: proxy)
                    .onScrollPhaseChange { _, phase in
                        if phase == .tracking || phase == .interacting || phase == .decelerating {
                            cancelRecommendationScroll()
                        }
                    }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(action: closeDetail) {
                        Label("Schließen", systemImage: "xmark")
                            .labelStyle(.iconOnly)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("search.detail.recommendations.close")
                }
            }
        } else {
            scrollContent(proxy: nil)
        }
    }

    private func scrollContent(proxy: ScrollViewProxy?) -> some View {
        let feed = recommendationFeed(coordinator: loadCoordinator, store: feedback, actions: feedbackActions)
        return ScrollView {
            MovieDetailReadableContent {
                detailContent(onDone: closeDetail)
                if let proxy {
                    if recommendationFocus.canReveal(hasMatches: feed.presentation != nil || !feed.isReady,
                                                     revalidating: loadCoordinator.isRevalidatingMetadata) {
                        focusedSection(proxy: proxy, feed: feed)
                    }
                } else if let matches = feed.presentation {
                    recommendationsSection(matches, feed: feed)
                } else if !feed.isReady, !loadCoordinator.recommendations.isEmpty {
                    Text("Mehr wie dieser Film").font(.headline)
                }
            }
        }
        .accessibilityIdentifier("search.detail.scroll")
        .scrollBounceBehavior(.basedOnSize, axes: .vertical)
        .safeAreaInset(edge: .bottom, spacing: 0) { feed.status }
    }

    private func recommendationsSection(_ presentation: MovieRecommendationsPresentation,
                                        feed: MovieDetailRecommendationFeed) -> some View {
        MovieRecommendationsSectionView(
            presentation: presentation,
            onOpenDetail: openMetadataDetail,
            onAddToBacklog: addMetadataResultToBacklog,
            onHide: feed.onHide
        )
    }

    private func focusedSection(proxy: ScrollViewProxy, feed: MovieDetailRecommendationFeed) -> some View {
        let anchor = RecommendationSectionAnchor(movieID: result.id)
        return VStack(spacing: 0) {
            if let matches = feed.presentation {
                recommendationsSection(matches, feed: feed)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("search.detail.recommendations")
            } else if !feed.isReady {
                Text("Mehr wie dieser Film").font(.headline)
            } else {
                SearchResultDetailSectionCard(title: "Mehr wie dieser Film") {
                    Text("Derzeit keine weiteren Vorschläge verfügbar")
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("search.detail.recommendations.unavailable")
                }
            }
        }
        .id(anchor)
        .task { @MainActor in
            // The target itself has mounted. No timing assumption about the
            // coordinator, and no new request when stale data is revalidated.
            await Task.yield()
            guard !Task.isCancelled,
                  recommendationFocus.consume(for: anchor.movieID,
                                              isCurrent: isCurrentContext && !hasPresentedChild) else { return }
            var transaction = Transaction(animation: accessibility.reduceMotion ? nil : .easeInOut(duration: 0.25))
            transaction.disablesAnimations = accessibility.reduceMotion
            withTransaction(transaction) { proxy.scrollTo(anchor, anchor: .top) }
        }
    }
}
