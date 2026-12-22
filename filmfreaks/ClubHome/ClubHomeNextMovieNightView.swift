internal import SwiftUI

/// The dominant content surface. All writing remains in the existing detail.
struct ClubHomeNextMovieNightView: View {
    let snapshot: ClubHomeSnapshot
    @Environment(\.appNavigation) private var navigate
    @Environment(\.calendar) private var calendar
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ClubHomeTheme private var colors

    var body: some View {
        let focus = snapshot.nextMovieNight.map {
            ClubHomeNightText(night: $0, context: snapshot.context, calendar: calendar,
                              locale: locale, timeZone: timeZone)
        }
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 8) {
            ClubHomeNightTitle(title: focus?.heading ?? "Nächster Filmabend")
            if let focus {
                nextNight(focus)
            } else {
                ClubHomeNoMovieNightView(isLoading: snapshot.sourceState.isLoading,
                    hasRefreshMessage: snapshot.sourceState.refreshMessage != nil)
                if !snapshot.sourceState.isLoading {
                    Button(action: { open(.calendar) }) {
                        Label("Filmabend planen", systemImage: "calendar.badge.plus")
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: colors.palette == nil ? nil : .infinity, minHeight: 44)
                    }
                    .appearancePrimaryAction(displaySettings)
                    .controlSize(.large)
                    .accessibilityIdentifier("shell.club.plan-night")
                }
            }
            ClubHomeDivider()
            planningActions
        }
        .modifier(ClubHomeSurface(emphasized: true))
    }

    private func nextNight(_ focus: ClubHomeNightText) -> some View {
        let night = focus.night
        return VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 6) {
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 8) {
                if let movie = night.event.suggestedMovie {
                    ClubHomeMovieNightHeaderView(movie: movie, night: night, context: snapshot.context)
                } else {
                    if colors.palette != nil {
                        ClubHomeNightStatus(title: night.clubStatusText)
                    } else {
                        Text(night.clubStatusText).font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                    }
                    Text("Der Film ist noch offen.").font(.title2.bold())
                        .fixedSize(horizontal: false, vertical: true)
                }
                ClubHomeMovieNightDateView(night: night)
                if let scheduling = night.event.planningEvent.explicitScheduling {
                    Text("Festgelegt von \(scheduling.memberName)")
                        .font(.subheadline).foregroundStyle(colors.details)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(focus.acceptance).font(.subheadline).foregroundStyle(colors.details)
                    .fixedSize(horizontal: false, vertical: true)
                Label {
                    Text(night.clubOwnResponseText)
                } icon: {
                    Image(systemName: focus.responseSymbol)
                        .foregroundStyle(colors.palette?.accent ?? .primary)
                }
                .font(.subheadline.weight(.medium))
                .fixedSize(horizontal: false, vertical: true)
            }
            // One combined actionable VoiceOver element below describes all
            // visible details; the decorative poster/calendar are not repeated.
            .accessibilityHidden(true)
            Button(action: { open(.movieNight(eventID: night.event.id)) }) {
                Label("Filmabend öffnen", systemImage: "calendar")
                    .fontWeight(colors.palette == nil ? nil : .semibold)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .appearancePrimaryAction(displaySettings)
            .accessibilityLabel(focus.actionLabel)
            .accessibilityHint("Öffnet die vorhandenen Filmabenddetails mit Antworten und Status.")
            .accessibilityIdentifier("shell.club.next-night")
        }
    }

    private var planningActions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: displaySettings.metrics.rowHStackSpacing) {
                calendarButton
                rouletteButton
                pollsButton
            }
            .fixedSize()
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                calendarButton
                rouletteButton
                pollsButton
            }
        }
    }

    private var calendarButton: some View {
        ClubHomeSecondaryButton(title: "Kalender", systemImage: "calendar") { open(.calendar) }
            .controlSize(.large)
            .accessibilityIdentifier("shell.club.calendar")
    }

    private var rouletteButton: some View {
        ClubHomeSecondaryButton(title: "Roulette", systemImage: "dice") { open(.roulette) }
            .controlSize(.large)
            .accessibilityIdentifier("shell.club.roulette")
    }

    private var pollsButton: some View {
        ClubHomeSecondaryButton(title: "Abstimmungen", systemImage: "checklist") { open(.polls) }
            .controlSize(.large)
            .accessibilityIdentifier("shell.club.polls")
    }

    private func open(_ action: ClubHomeAction) {
        navigate(.club(.init(context: snapshot.context, action: action)))
    }
}
