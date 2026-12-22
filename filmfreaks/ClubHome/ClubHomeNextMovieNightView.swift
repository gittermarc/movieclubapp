internal import SwiftUI

/// The dominant content surface. All writing remains in the existing detail.
struct ClubHomeNextMovieNightView: View {
    let snapshot: ClubHomeSnapshot
    @Environment(\.appNavigation) private var navigate
    @Environment(\.calendar) private var calendar
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 8) {
            Text(focusHeading)
                .font(.title2.bold())
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("shell.club.night-heading")
            if let night = snapshot.nextMovieNight {
                nextNight(night)
            } else {
                ClubHomeNoMovieNightView(isLoading: snapshot.sourceState.isLoading,
                    hasRefreshMessage: snapshot.sourceState.refreshMessage != nil)
                if !snapshot.sourceState.isLoading {
                    Button("Filmabend planen", systemImage: "calendar.badge.plus") { open(.calendar) }
                        .appearancePrimaryAction(displaySettings)
                        .controlSize(.large)
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("shell.club.plan-night")
                }
            }
            Divider()
            planningActions
        }
        .modifier(ClubHomeSurface(emphasized: true))
    }

    private func nextNight(_ night: ClubHomeMovieNightSnapshot) -> some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 6) {
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 8) {
                if let movie = night.event.suggestedMovie {
                    ClubHomeMovieNightHeaderView(movie: movie, night: night, context: snapshot.context)
                } else {
                    Text(night.clubStatusText).font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Der Film ist noch offen.").font(.title2.bold())
                        .fixedSize(horizontal: false, vertical: true)
                }
                ClubHomeMovieNightDateView(night: night)
                if let scheduling = night.event.planningEvent.explicitScheduling {
                    Text("Festgelegt von \(scheduling.memberName)")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(acceptanceText(night)).font(.subheadline).foregroundStyle(.secondary)
                Label(night.clubOwnResponseText, systemImage: responseSymbol(night.ownResponse))
                    .font(.subheadline.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
            }
            // One combined actionable VoiceOver element below describes all
            // visible details; the decorative poster/calendar are not repeated.
            .accessibilityHidden(true)
            Button(action: { open(.movieNight(eventID: night.event.id)) }) {
                Label("Filmabend öffnen", systemImage: "calendar")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .appearancePrimaryAction(displaySettings)
            .accessibilityLabel(accessibilitySummary(night))
            .accessibilityHint("Öffnet die vorhandenen Filmabenddetails mit Antworten und Status.")
            .accessibilityIdentifier("shell.club.next-night")
        }
    }

    private func acceptanceText(_ night: ClubHomeMovieNightSnapshot) -> String {
        if snapshot.context.hasCurrentMembers, night.currentMemberCount > 0 {
            return night.clubAcceptanceText
        }
        return "Zusagen werden mit den aktuellen Mitgliedern angezeigt."
    }

    private func accessibilitySummary(_ night: ClubHomeMovieNightSnapshot) -> String {
        [focusHeading, night.clubStatusText, night.event.suggestedMovie?.title ?? "Der Film ist noch offen.",
         night.event.suggestedMovie?.year ?? "",
         night.clubDateText(calendar: calendar, locale: locale, timeZone: timeZone),
         night.timing.notice ?? "", acceptanceText(night),
         night.event.planningEvent.explicitScheduling.map { "Festgelegt von \($0.memberName)" } ?? "",
         night.clubOwnResponseText, "Filmabend öffnen"].filter { !$0.isEmpty }.joined(separator: ". ")
    }

    private var focusHeading: String {
        guard let night = snapshot.nextMovieNight else { return "Nächster Filmabend" }
        return night.timing.heading(start: night.event.proposedStart,
            calendar: calendar, locale: locale, timeZone: timeZone)
    }

    private func responseSymbol(_ response: ClubHomeOwnResponse) -> String {
        switch response {
        case .accepted: return "checkmark.circle"
        case .declined: return "xmark.circle"
        case .pending: return "clock"
        case .needsAnswer: return "arrow.clockwise.circle"
        case .unavailable: return "person.crop.circle"
        }
    }

    private var planningActions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: displaySettings.metrics.rowHStackSpacing) { calendarButton; rouletteButton; pollsButton }
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                calendarButton
                rouletteButton
                pollsButton
            }
        }
    }

    private var calendarButton: some View {
        Button("Kalender", systemImage: "calendar") { open(.calendar) }
            .buttonStyle(.bordered).controlSize(.large).frame(minHeight: 44)
            .accessibilityIdentifier("shell.club.calendar")
    }

    private var rouletteButton: some View {
        Button("Roulette", systemImage: "dice") { open(.roulette) }
            .buttonStyle(.bordered).controlSize(.large).frame(minHeight: 44)
            .accessibilityIdentifier("shell.club.roulette")
    }

    private var pollsButton: some View {
        Button("Abstimmungen", systemImage: "checklist") { open(.polls) }
            .buttonStyle(.bordered).controlSize(.large).frame(minHeight: 44)
            .accessibilityIdentifier("shell.club.polls")
    }

    private func open(_ action: ClubHomeAction) {
        navigate(.club(.init(context: snapshot.context, action: action)))
    }
}
