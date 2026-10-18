import Foundation
internal import SwiftUI

struct ClubHomeSectionTitle: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.title2.bold())
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Uses opaque semantic surfaces, so reduced transparency needs no material fallback.
struct ClubHomeSurface: ViewModifier {
    @EnvironmentObject private var displaySettings: DisplaySettings

    func body(content: Content) -> some View {
        content
            .padding(displaySettings.metrics.cardPadding + 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                displaySettings.cardStyle == .plain ? Color.clear : Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
            )
    }
}

struct ClubHomeStatusView: View {
    let title: String
    let message: String
    var isLoading = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if isLoading {
                ProgressView().accessibilityLabel(title)
            }
            Text(title).font(.headline)
            Text(message).font(.subheadline).foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .modifier(ClubHomeSurface())
    }
}

struct ClubHomeActionRow<Content: View>: View {
    let action: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 10) {
                content()
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// These are formatting labels, never eligibility or response calculations.
extension ClubHomeMovieNightSnapshot {
    var clubStatusText: String {
        switch event.status {
        case .open: return "Vorschlag"
        case .scheduled: return "Geplant"
        case .cancelled: return "Abgesagt"
        }
    }

    var clubOwnResponseText: String {
        switch ownResponse {
        case .unavailable: return "Wähle dein Profil, um deine Antwort zu sehen."
        case .pending: return "Deine Antwort steht aus."
        case .accepted: return "Du hast zugesagt."
        case .declined: return "Du hast abgesagt."
        }
    }

    var clubDateText: String {
        event.proposedStart.formatted(.dateTime.weekday(.wide).day().month(.wide).year().hour().minute())
    }

    func clubDateText(calendar: Calendar, locale: Locale, timeZone: TimeZone) -> String {
        event.proposedStart.formatted(Date.FormatStyle(locale: locale, calendar: calendar, timeZone: timeZone)
            .weekday(.wide).day().month(.wide).year().hour().minute())
    }

    var clubAcceptanceText: String {
        "Zusagen: \(acceptedMemberCount). Aktuelle Mitglieder: \(currentMemberCount)."
    }
}
