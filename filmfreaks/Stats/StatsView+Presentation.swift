import Foundation
internal import SwiftUI

extension StatsView {
    var isCalculating: Bool { viewModel.phase(for: statsRefreshInputs) == .calculating }

    func sectionBinding(_ section: StatsPresentationSection) -> Binding<Bool> {
        Binding(get: { presentation.expandedSections.contains(section) }, set: { expanded in
            if expanded { presentation.expandedSections.insert(section) }
            else { presentation.expandedSections.remove(section) }
        })
    }

    @ViewBuilder
    func sectionContent(_ section: StatsPresentationSection) -> some View {
        switch section {
        case .taste:
            ratingDimensionsCard
            tasteDynamicsAnchor
            pickInsightsCard
            criticsCard
        case .filmYear:
            trendsCard
            highlightsCard
            genresCard
            actorsCard
            locationsCard
        case .members:
            groupHealthCard
            ratingsPerPersonCard
            suggestionsCard
            suggestionQualityCard
        }
    }

    private var tasteDynamicsAnchor: some View {
        let context = movieStore.ratingWriteContext
        return tasteDynamicsCard
            .id(AppStatisticsDestination.tasteDynamics)
            .accessibilityIdentifier("stats.tasteDynamics")
            .onChange(of: context, initial: true) { _, next in
                guard movieStore.ratingWriteContext == next else { return }
                presentation.setTasteAnchorMounted(true, in: next)
            }
            .onDisappear {
                presentation.setTasteAnchorMounted(false, in: context)
            }
    }

    func applyScrollRequest(using proxy: ScrollViewProxy) async {
        let context = movieStore.ratingWriteContext
        guard !Task.isCancelled, let request = scrollRequest, presentation.receive(request, in: context) else { return }
        // The section opens even before the local build finishes. Its anchor's
        // mounting event restarts this task, rather than guessing layout delays.
        guard presentation.scrollTarget(for: request, in: context,
            localSnapshotIsReady: !isCalculating) != nil else { return }
        await Task.yield()
        guard !Task.isCancelled, scrollRequest?.id == request.id,
              let target = presentation.scrollTarget(for: request, in: movieStore.ratingWriteContext,
                  localSnapshotIsReady: !isCalculating) else { return }
        proxy.scrollTo(target, anchor: .top)
        presentation.didScroll(request, in: movieStore.ratingWriteContext)
    }

    @ViewBuilder
    var secondaryDestinations: some View {
        if let onNavigate {
            StatsDashboardCard(title: "Weitere Ansichten", systemImage: "arrow.up.right.square") {
                VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                    Button { onNavigate(.timeline) } label: {
                        Label("Timeline – Filme im Verlauf", systemImage: "rectangle.stack")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                    .accessibilityIdentifier("shell.stats.timeline")
                    Button { onNavigate(.goals) } label: {
                        Label("Ziele – gemeinsam dranbleiben", systemImage: "target")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                    .accessibilityIdentifier("shell.stats.goals")
                    Button { onNavigate(.yearInReview(UUID())) } label: {
                        Label("Jahresrückblick", systemImage: "calendar.badge.clock")
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                    .accessibilityIdentifier("shell.stats.yearInReview")
                }
                .appearanceSecondaryAction()
            }
        }
    }
}
