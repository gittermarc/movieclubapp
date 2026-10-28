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

    @EnvironmentObject private var displaySettings: DisplaySettings
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var users: UserStore
    @EnvironmentObject private var nights: MovieNightStore
    @Environment(\.movieNightCompletion) private var completionCoordinator
    @Environment(\.appRatingHandoff) private var handoff
    @Environment(\.appContextTransition) private var contextTransition
    @State private var selectedSection: MovieNightPlanningSection
    @State private var reminderOverview: MovieNightReminderOverviewRequest?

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
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { openReminderOverview() } label: {
                        Image(systemName: "bell.badge")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Persönliche Erinnerungswünsche auf diesem Gerät")
                    .accessibilityIdentifier("movieNight.planning.reminders")
                    .disabled(users.selectedUser == nil || users.currentGroupId != movies.currentGroupId)
                }
            }
            .navigationDestination(isPresented: Binding(
                get: { reminderOverview != nil },
                set: { if !$0 { reminderOverview = nil } }
            )) {
                if let request = reminderOverview {
                    MovieNightReminderOverviewView(request: request)
                }
            }
    }

    @ViewBuilder
    private var sectionContent: some View {
        switch selectedSection {
        case .calendar:
            MovieNightCalendarContentView(initialDate: completionCoordinator?.now() ?? .now)
        case .roulette:
            MovieRouletteView()
        case .polls:
            MovieNightPollListView()
        }
    }

    private var planningSectionPicker: some View {
        MovieNightPlanningSectionPicker(selection: Binding(get: { selectedSection }, set: { section in
            guard section != selectedSection else { return }
            let context = movies.ratingWriteContext
            let identity = MovieNightPresentationIdentity(movies: movies, users: users, nights: nights)
            if let handoff {
                handoff.request({ selectedSection = section }, admission: {
                    identity.isCurrent && movies.ratingWriteContext == context
                })
            }
            else { selectedSection = section }
        }))
            .padding(.horizontal, 16)
            .padding(.vertical, displaySettings.metrics.cardInnerSpacing)
            .movieNightBarSurface()
    }

    private func openReminderOverview() {
        guard let request = MovieNightReminderOverviewRequest(movies: movies, users: users, nights: nights) else { return }
        let open: @MainActor () -> Void = {
            guard request.identity.isCurrent else { return }
            reminderOverview = request
        }
        if let contextTransition { contextTransition(open, onCancel: {}) }
        else if let handoff { handoff.request(open, admission: { request.identity.isCurrent }) }
        else { open() }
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
