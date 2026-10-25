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
    var emphasized = false
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    func body(content: Content) -> some View {
        content
            .padding(displaySettings.metrics.cardPadding + 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                let shape = RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
                ZStack {
                    shape.fill(displaySettings.cardStyle == .plain
                        ? Color.clear : Color(.secondarySystemGroupedBackground))
                    if emphasized, displaySettings.cardStyle == .cards,
                       !accessibility.reduceTransparency, !accessibility.increasedContrast {
                        shape.fill(LinearGradient(colors: [displaySettings.tintUltraSoftBackground, .clear],
                            startPoint: .topLeading, endPoint: .bottomTrailing))
                    }
                }
            }
            .overlay {
                if emphasized || accessibility.increasedContrast {
                    RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
                        .strokeBorder(accessibility.increasedContrast ? Color.primary : displaySettings.tintStroke,
                                      lineWidth: accessibility.increasedContrast ? 1.5 : 1)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }
}

struct ClubHomeStatusView: View {
    let title: String
    let message: String
    var isLoading = false
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if isLoading {
                if accessibility.reduceMotion {
                    Image(systemName: "clock").accessibilityHidden(true)
                } else {
                    ProgressView().accessibilityHidden(true)
                }
            }
            Text(title).font(.headline)
            Text(message).font(.subheadline).foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .modifier(ClubHomeSurface())
        .accessibilityElement(children: .combine)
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
        if event.planningEvent.schedulingIssue != nil, event.status != .cancelled {
            return "Festlegung nicht lesbar"
        }
        switch effectiveStatus ?? event.status {
        case .open: return "Vorschlag"
        case .scheduled: return event.planningEvent.hasExplicitScheduling ? "Festgelegt" : "Geplant"
        case .cancelled: return "Abgesagt"
        }
    }

    var clubOwnResponseText: String {
        if event.planningPayload != nil, event.termIdentity == nil {
            return "Planungsdaten nicht lesbar. Bitte den Filmabend prüfen."
        }
        switch ownResponse {
        case .unavailable: return "Wähle dein Profil, um deine Antwort zu sehen."
        case .pending: return "Deine Antwort steht aus."
        case .needsAnswer: return "Erneut antworten: Bitte den aktuellen Termin prüfen."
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
        "\(acceptedMemberCount) dabei · \(declinedMemberCount) abgesagt · \(openMemberCount) offen"
    }
}
