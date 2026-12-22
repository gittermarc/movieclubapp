//
//  StatsView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 29.11.25.
//

internal import SwiftUI
import Foundation

struct StatsView: View {
    let scrollRequest: AppStatisticsScrollRequest?
    let onNavigate: ((AppStatisticsDestination) -> Void)?

    init(scrollRequest: AppStatisticsScrollRequest? = nil,
         onNavigate: ((AppStatisticsDestination) -> Void)? = nil,
         viewModel: StatsViewModel? = nil, personDetails: StatsPersonDetailsModel? = nil) {
        self.scrollRequest = scrollRequest
        self.onNavigate = onNavigate
        _viewModel = StateObject(wrappedValue: viewModel ?? StatsViewModel())
        _personDetails = StateObject(wrappedValue: personDetails ?? StatsPersonDetailsModel())
    }

    @StatsTheme var statsTheme
    @EnvironmentObject var movieStore: MovieStore
    @EnvironmentObject var userStore: UserStore
    @EnvironmentObject var displaySettings: DisplaySettings
    @Environment(\.layoutDirection) var layoutDirection
    @Environment(\.dynamicTypeSize) var dynamicTypeSize
    @Environment(\.locale) var locale

    @State var selectedRange: StatsTimeRange = .all
    @State var selectedLocationFilter: String? = nil
    @State var selectionContext: MovieRatingWriteContext?
    @State var presentation = StatsPresentationState()

    @StateObject var viewModel: StatsViewModel

    // Darsteller UI
    @State var showAllActors: Bool = false
    @State var actorsDisclosureExpanded: Bool = false

    let collapsedActorsCount: Int = 25
    let expandedActorsCount: Int = 50

    // Drilldown
    @State var selectedDrilldown: StatsScopedSelection<StatsDrilldown>? = nil

    // Actor Sheet
    @StateObject var personDetails: StatsPersonDetailsModel
    @State var showingActorSheet: Bool = false

    // Genre Sheet
    @State var selectedGenreDrilldown: StatsScopedSelection<String>? = nil

    static let recentDateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .medium
        return df
    }()

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
                    filterCard
                        .id(AppStatisticsDestination.overview)
                    StatsSnapshotStatusView(phase: viewModel.phase(for: statsRefreshInputs))
                    overviewSummary
                        .redacted(reason: isCalculating ? .placeholder : [])
                        .accessibilityHidden(isCalculating)
                    ForEach(StatsPresentationSection.allCases) { section in
                        StatsPresentationSectionView(section: section, isExpanded: sectionBinding(section)) {
                            sectionContent(section)
                                .redacted(reason: isCalculating ? .placeholder : [])
                                .disabled(isCalculating)
                                .accessibilityHidden(isCalculating)
                        }
                    }
                    secondaryDestinations
                }
                .appSectionReadableWidth()
                .padding(.horizontal)
                .padding(.top, 12)
                .padding(.bottom, 22)
            }
            .accessibilityIdentifier("stats.scroll")
            .task(id: StatsPresentationScrollInput(request: scrollRequest,
                context: movieStore.ratingWriteContext, localSnapshotIsReady: !isCalculating,
                tasteAnchorContext: presentation.tasteAnchorContext)) {
                await applyScrollRequest(using: proxy)
            }
            .background((statsTheme.palette?.canvas ?? Color(.systemGroupedBackground)).ignoresSafeArea())
            .navigationTitle("Statistiken")
            .modifier(MovieDetailBar())
            .task(id: statsRefreshInputs) {
                refreshStatsSnapshot()
            }
            .onChange(of: movieStore.ratingWriteContext, initial: true) { _, _ in
                resetGroupSelections()
            }
            .onChange(of: actorsDisclosureExpanded) {
                handleActorsDisclosureExpandedChange()
            }
            .sheet(isPresented: $showingActorSheet, onDismiss: {
                personDetails.clear()
                viewModel.actorsModel.setInteraction(expanded: actorsDisclosureExpanded,
                    showingDetails: false, for: statsRefreshInputs)
            }) {
                actorDetailSheet()
            }
            .sheet(item: $selectedGenreDrilldown) { selection in
                if selection.isCurrent(in: movieStore.ratingWriteContext) {
                    genreMoviesSheet(for: selection.value)
                        .modifier(MovieDetailAppearance())
                }
            }
            .sheet(item: $selectedDrilldown) { drilldown in
                if drilldown.isCurrent(in: movieStore.ratingWriteContext) {
                    drilldownMoviesSheet(drilldown.value)
                        .modifier(MovieDetailAppearance())
                }
            }
        }
        .modifier(MovieDetailAppearance())
    }
}

#Preview {
    NavigationStack {
        StatsView()
            .environmentObject(MovieStore.preview())
            .environmentObject(UserStore.preview())
            .environmentObject(DisplaySettings())
    }
}
