internal import SwiftUI

/// Keeps the existing entrances; PR 5 can compose the same prepared snapshot into its dashboard.
struct ClubHomeView: View {
    let onboarding: ContentOnboarding.State
    let onGroups: () -> Void
    let onMembers: () -> Void
    @Environment(\.appNavigation) private var navigate
    @EnvironmentObject private var model: ClubHomeModel
    @State private var checklistExpanded = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if onboarding.shouldShowChecklist {
                    ContentOnboardingChecklistView(
                        isExpanded: $checklistExpanded,
                        stepsCompletedCount: onboarding.stepsCompletedCount,
                        isGroupStepComplete: onboarding.isGroupStepComplete,
                        isMembersStepComplete: onboarding.isMembersStepComplete,
                        isFirstMovieStepComplete: onboarding.isFirstMovieStepComplete,
                        isFirstRatingStepComplete: onboarding.isFirstRatingStepComplete,
                        hasAnyMoviesInCurrentGroup: onboarding.hasAnyMoviesInCurrentGroup,
                        onTapGroups: onGroups, onTapMembers: onMembers,
                        onTapSearch: { navigate(.discover(focusSearch: true)) }
                    )
                }

                Text("Euer nächster Filmabend")
                    .font(.title2.bold())
                Text("Plant einen Termin, findet einen Film oder schaut, was im Club passiert ist.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                entrance("Filmabende & Kalender", subtitle: nextNightSummary,
                         image: "calendar", intent: .calendar, identifier: "shell.club.calendar")
                entrance("Roulette", subtitle: "Gemeinsam einen Film aus dem Backlog finden",
                         image: "dice", intent: .roulette, identifier: "shell.club.roulette")
                entrance("Aktivitäten", subtitle: "Alle Neuigkeiten aus eurer Gruppe",
                         image: "sparkles", intent: .activity, identifier: "shell.club.activity")
                Button { navigate(.moviesMissingOwnRatings) } label: {
                    Label(missingRatingsTitle, systemImage: "star.bubble")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("shell.club.missing-ratings")
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Club")
        .accessibilityIdentifier("shell.tab.club")
    }

    private var nextNightSummary: String {
        guard let night = model.snapshot?.nextMovieNight else { return "Termine planen und Zusagen ansehen" }
        let date = night.event.proposedStart.formatted(date: .abbreviated, time: .shortened)
        switch night.event.status {
        case .open: return "Vorschlag: \(date)"
        case .scheduled: return "Geplant: \(date)"
        case .cancelled: return "Termine planen und Zusagen ansehen"
        }
    }

    private var missingRatingsTitle: String {
        guard let snapshot = model.snapshot, snapshot.context.hasPersonalContext else {
            return "Meine fehlenden Bewertungen"
        }
        return "Meine fehlenden Bewertungen (\(snapshot.missingRatingCount))"
    }

    private func entrance(_ title: String, subtitle: String, image: String,
                          intent: AppNavigationIntent, identifier: String) -> some View {
        Button { navigate(intent) } label: {
            HStack(spacing: 14) {
                Image(systemName: image).font(.title2).frame(width: 32)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline)
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.secondary)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}
