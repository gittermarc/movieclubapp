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
    @ClubHomeTheme private var colors

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
        content
            .foregroundStyle(colors.text)
            .padding(displaySettings.metrics.cardPadding + 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack {
                    shape.fill(colors.surface(emphasized: emphasized))
                    if emphasized, let highlight = colors.heroHighlight {
                        shape.fill(LinearGradient(colors: [highlight, .clear],
                            startPoint: .topLeading, endPoint: .bottomTrailing))
                    }
                }
            }
            .overlay {
                if let edge = colors.edge(emphasized: emphasized) {
                    shape.strokeBorder(edge, lineWidth: colors.edgeWidth(emphasized: emphasized))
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
    @ClubHomeTheme private var colors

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
            Text(message).font(.subheadline).foregroundStyle(colors.details)
        }
        .fixedSize(horizontal: false, vertical: true)
        .modifier(ClubHomeSurface())
        .accessibilityElement(children: .combine)
    }
}

struct ClubHomeActionRow<Content: View>: View {
    @ClubHomeTheme private var colors
    let action: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 10) {
                content()
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(colors.details)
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
