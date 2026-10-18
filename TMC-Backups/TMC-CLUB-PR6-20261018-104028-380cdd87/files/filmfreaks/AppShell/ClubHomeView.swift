internal import SwiftUI

/// Composes the read-only Club projection. Every destination retains the displayed context.
struct ClubHomeView: View {
    let onboarding: ContentOnboarding.State
    let onGroups: () -> Void
    let onMembers: () -> Void
    let onRefresh: () async -> Void

    @Environment(\.appNavigation) private var navigate
    @EnvironmentObject private var model: ClubHomeModel
    @EnvironmentObject private var displaySettings: DisplaySettings
    @State private var checklistExpanded = true

    init(
        onboarding: ContentOnboarding.State, onGroups: @escaping () -> Void,
        onMembers: @escaping () -> Void, onRefresh: @escaping () async -> Void = {}
    ) {
        self.onboarding = onboarding
        self.onGroups = onGroups
        self.onMembers = onMembers
        self.onRefresh = onRefresh
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: displaySettings.metrics.rowPadding * 2) {
                if onboarding.shouldShowChecklist {
                    checklist(context: model.snapshot?.context)
                }
                if let snapshot = model.snapshot {
                    dashboard(snapshot)
                } else {
                    ClubHomeStatusView(
                        title: "Club wird geladen", message: "Deine Gruppe und ihre Aufgaben werden vorbereitet.",
                        isLoading: true
                    )
                    .accessibilityIdentifier("shell.club.loading")
                }
            }
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(displaySettings.metrics.rowPadding + 6)
        }
        .refreshable { await onRefresh() }
        .background(Color(.systemGroupedBackground))
        .fontDesign(displaySettings.preferredFontDesign)
        .tint(displaySettings.tintColor)
        .navigationTitle("Club")
        .accessibilityIdentifier("shell.tab.club")
    }

    private func checklist(context: ClubHomeContext?) -> some View {
        ContentOnboardingChecklistView(
            isExpanded: $checklistExpanded,
            stepsCompletedCount: onboarding.stepsCompletedCount,
            isGroupStepComplete: onboarding.isGroupStepComplete,
            isMembersStepComplete: onboarding.isMembersStepComplete,
            isFirstMovieStepComplete: onboarding.isFirstMovieStepComplete,
            isFirstRatingStepComplete: onboarding.isFirstRatingStepComplete,
            hasAnyMoviesInCurrentGroup: onboarding.hasAnyMoviesInCurrentGroup,
            onTapGroups: onGroups, onTapMembers: onMembers,
            onTapSearch: {
                guard let context else { return }
                navigate(.club(.init(context: context, action: .discover)))
            }
        )
    }

    @ViewBuilder
    private func dashboard(_ snapshot: ClubHomeSnapshot) -> some View {
        if snapshot.sourceState.isLoading {
            ClubHomeStatusView(
                title: "Club wird aktualisiert", message: "Verfügbare Inhalte bleiben darunter erreichbar.",
                isLoading: true
            )
            .accessibilityIdentifier("shell.club.loading")
        }
        if let message = snapshot.sourceState.refreshMessage {
            ClubHomeStatusView(title: "Aktualisierung nicht vollständig", message: message)
                .accessibilityIdentifier("shell.club.refresh-message")
        }
        ClubHomeNextMovieNightView(snapshot: snapshot)
        ClubHomePersonalTasksView(snapshot: snapshot, onMembers: onMembers)
        ClubHomeActivityPreviewView(snapshot: snapshot)
        ClubHomeProgressView(snapshot: snapshot)
    }
}
