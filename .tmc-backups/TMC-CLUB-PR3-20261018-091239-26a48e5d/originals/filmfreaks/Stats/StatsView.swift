//
//  StatsView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 29.11.25.
//

internal import SwiftUI
import Foundation

struct StatsView: View {

    @EnvironmentObject var movieStore: MovieStore
    @EnvironmentObject var userStore: UserStore
    @EnvironmentObject var displaySettings: DisplaySettings

    @State var selectedRange: StatsTimeRange = .all
    @State var selectedLocationFilter: String? = nil
    @State var selectionContext: MovieRatingWriteContext?

    @StateObject var viewModel = StatsViewModel()

    // Darsteller UI
    @State var showAllActors: Bool = false
    @State var actorsDisclosureExpanded: Bool = false

    let collapsedActorsCount: Int = 25
    let expandedActorsCount: Int = 50

    // Drilldown
    @State var selectedDrilldown: StatsScopedSelection<StatsDrilldown>? = nil

    // Actor Sheet
    @StateObject var personDetails = StatsPersonDetailsModel()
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
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {

                filterCard

                heroCard

                kpiRow

                groupHealthCard

                ratingDimensionsCard

                tasteDynamicsCard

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
            .padding(.horizontal)
            .padding(.top, 12)
            .padding(.bottom, 22)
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
        .sheet(isPresented: $showingActorSheet, onDismiss: { personDetails.clear() }) {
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

#Preview {
    NavigationStack {
        StatsView()
            .environmentObject(MovieStore.preview())
            .environmentObject(UserStore.preview())
            .environmentObject(DisplaySettings())
    }
}
