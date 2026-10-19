//
//  MovieNightPlanningView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 15.04.26.
//

internal import SwiftUI

/// Embeddable planning hub. Its host supplies the navigation stack and any
/// presentation-specific dismissal action.
struct MovieNightPlanningView: View {

    @State private var selectedSection: MovieNightPlanningSection

    init(initialSection: MovieNightPlanningSection = .defaultSection) {
        _selectedSection = State(initialValue: initialSection)
    }

    var body: some View {
        sectionContent
            .navigationTitle(selectedSection.navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .top, spacing: 0) {
                planningSectionPicker
            }
    }

    @ViewBuilder
    private var sectionContent: some View {
        switch selectedSection {
        case .calendar:
            MovieNightCalendarContentView()
        case .roulette:
            MovieRouletteView()
        }
    }

    private var planningSectionPicker: some View {
        VStack(spacing: 8) {
            Picker("Bereich", selection: $selectedSection) {
                ForEach(MovieNightPlanningSection.allCases) { section in
                    Text(section.title).tag(section)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("movieNight.planning.section")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

#Preview {
    MovieNightPlanningSheetView(initialSection: .calendar)
        .environmentObject(MovieStore.preview())
        .environmentObject(MovieNightStore.preview())
        .environmentObject(UserStore.preview())
        .environmentObject(CloudKitGroupStore())
        .environmentObject(DisplaySettings())
}
