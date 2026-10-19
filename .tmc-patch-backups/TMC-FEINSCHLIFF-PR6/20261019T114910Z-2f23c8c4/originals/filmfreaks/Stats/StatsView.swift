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

    @EnvironmentObject var movieStore: MovieStore
    @EnvironmentObject var userStore: UserStore
    @EnvironmentObject var displaySettings: DisplaySettings

    @State var selectedRange: StatsTimeRange = .all
    @State var selectedLocationFilter: String? = nil
    @State var selectionContext: MovieRatingWriteContext?
    @State private var lastAppliedScrollRequestID: UUID?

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

    static let monthFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "LLLL yyyy"
        return df
    }()

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {

                    if let onNavigate {
                        HStack(spacing: 12) {
                            Button { onNavigate(.timeline) } label: {
                                Label("Timeline", systemImage: "rectangle.stack")
                            }
                            .accessibilityIdentifier("shell.stats.timeline")
                            Button { onNavigate(.goals) } label: {
                                Label("Ziele", systemImage: "target")
                            }
                            .accessibilityIdentifier("shell.stats.goals")
                        }
                        .buttonStyle(.bordered)
                    }

                    filterCard
                        .id(AppStatisticsDestination.overview)

                    StatsSnapshotStatusView(phase: viewModel.phase(for: statsRefreshInputs))
                    Group {
                        heroCard

                        kpiRow

                        groupHealthCard

                        ratingDimensionsCard

                        tasteDynamicsCard
                            .id(AppStatisticsDestination.tasteDynamics)

                        pickInsightsCard

                        trendsCard

                        highlightsCard

                        criticsCard

                        // ✅ Bestehende Bereiche – erstmal nur "schöner" (kein neuer Funktionsumfang)
                        genresCard
                        actorsCard
                        locationsCard
                        suggestionsCard
                        suggestionQualityCard
                        ratingsPerPersonCard
                    }
                    .redacted(reason: viewModel.phase(for: statsRefreshInputs) == .calculating ? .placeholder : [])
                    .disabled(viewModel.phase(for: statsRefreshInputs) == .calculating)
                    .accessibilityHidden(viewModel.phase(for: statsRefreshInputs) == .calculating)
                }
                .appSectionReadableWidth()
                .padding(.horizontal)
                .padding(.top, 12)
                .padding(.bottom, 22)
            }
            .accessibilityIdentifier("stats.scroll")
            .task(id: StatsSnapshotScrollInput(request: scrollRequest,
                isReady: viewModel.phase(for: statsRefreshInputs) != .calculating)) {
                guard let request = scrollRequest, request.id != lastAppliedScrollRequestID else { return }
                guard request.target == .overview || viewModel.phase(for: statsRefreshInputs) != .calculating else { return }
                let context = movieStore.ratingWriteContext
                await Task.yield()
                guard !Task.isCancelled, scrollRequest?.id == request.id,
                      movieStore.ratingWriteContext == context else { return }
                proxy.scrollTo(request.target, anchor: .top)
                lastAppliedScrollRequestID = request.id
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Statistiken")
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
                }
            }
            .sheet(item: $selectedDrilldown) { drilldown in
                if drilldown.isCurrent(in: movieStore.ratingWriteContext) {
                    drilldownMoviesSheet(drilldown.value)
                }
            }
        }
    }
}

private nonisolated struct StatsSnapshotScrollInput: Equatable {
    let request: AppStatisticsScrollRequest?
    let isReady: Bool
}

#Preview {
    NavigationStack {
        StatsView()
            .environmentObject(MovieStore.preview())
            .environmentObject(UserStore.preview())
            .environmentObject(DisplaySettings())
    }
}
