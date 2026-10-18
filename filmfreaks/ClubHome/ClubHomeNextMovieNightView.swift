internal import SwiftUI

/// The only prominent content surface. Response controls stay in MovieNightDetailSheet.
struct ClubHomeNextMovieNightView: View {
    let snapshot: ClubHomeSnapshot
    @Environment(\.appNavigation) private var navigate
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 4) {
            ClubHomeSectionTitle(title: "Nächster Filmabend")
            if let night = snapshot.nextMovieNight {
                nextNight(night)
            } else if snapshot.sourceState.isLoading {
                Text("Die kommenden Termine werden geladen.")
                    .foregroundStyle(.secondary)
            } else {
                Text("Der nächste gemeinsame Abend wartet auf einen Termin.")
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Schlagt im Kalender einen Filmabend vor und plant ihn gemeinsam.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("Filmabend planen", systemImage: "calendar.badge.plus") {
                    open(.calendar)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("shell.club.plan-night")
            }
            Divider()
            planningActions
        }
        .modifier(ClubHomeSurface())
    }

    private func nextNight(_ night: ClubHomeMovieNightSnapshot) -> some View {
        ClubHomeActionRow(action: { open(.movieNight(eventID: night.event.id)) }) {
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                Text(night.clubStatusText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(displaySettings.tintColor)
                Text(night.clubDateText)
                    .font(.title3.bold())
                if let movie = night.event.suggestedMovie {
                    Text("Filmvorschlag: \(movie.title)")
                        .font(.headline)
                    if !movie.year.isEmpty {
                        Text(movie.year).font(.subheadline).foregroundStyle(.secondary)
                    }
                } else {
                    Text("Der Film ist noch offen.").foregroundStyle(.secondary)
                }
                if snapshot.context.hasCurrentMembers, night.currentMemberCount > 0 {
                    Text(night.clubAcceptanceText).font(.subheadline)
                } else {
                    Text("Zusagen werden mit den aktuellen Mitgliedern angezeigt.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Text(night.clubOwnResponseText)
                    .font(.subheadline.weight(.medium))
                Label("Filmabend öffnen", systemImage: "calendar")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(displaySettings.tintColor)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint("Öffnet die vorhandenen Filmabenddetails mit Antworten und Status.")
        .accessibilityIdentifier("shell.club.next-night")
    }

    private var planningActions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: displaySettings.metrics.rowHStackSpacing) {
                calendarButton
                rouletteButton
            }
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                calendarButton
                rouletteButton
            }
        }
    }

    private var calendarButton: some View {
        Button("Kalender", systemImage: "calendar") { open(.calendar) }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("shell.club.calendar")
    }

    private var rouletteButton: some View {
        Button("Roulette", systemImage: "dice") { open(.roulette) }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("shell.club.roulette")
    }

    private func open(_ action: ClubHomeAction) {
        navigate(.club(.init(context: snapshot.context, action: action)))
    }
}
