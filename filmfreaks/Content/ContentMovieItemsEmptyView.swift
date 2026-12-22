internal import SwiftUI

/// The same empty-state content is used by every movie presentation.
struct ContentMovieItemsEmptyView: View {
    @EnvironmentObject private var display: DisplaySettings
    @ContentLibraryTheme private var theme
    @MovieDetailAccessibility private var accessibility
    let state: ContentMovieItemsEmptyState
    var isBacklog: Bool = false
    var hasSearch: Bool = false
    var hasPersonFilter: Bool = false
    var hasPersonalFilter: Bool = false
    var onClearSearch: () -> Void = {}
    var onClearPersonFilter: () -> Void = {}
    var onClearPersonalFilter: () -> Void = {}
    var onSelectMember: () -> Void = {}
    var onFindMovie: () -> Void = {}

    var body: some View {
        VStack(spacing: 16) {
            if state == .loading {
                Group {
                    if accessibility.reduceMotion {
                        Label("Filme werden aktualisiert", systemImage: "clock")
                    } else {
                        ProgressView("Filme werden aktualisiert")
                    }
                }
                .foregroundStyle(theme.text)
                .frame(maxWidth: .infinity)
            } else {
                if let palette = theme.palette {
                    VStack(spacing: theme.metrics.cardInnerSpacing) {
                        Image(systemName: symbol).font(.largeTitle).foregroundStyle(palette.accent)
                            .accessibilityHidden(true)
                        Text(title).font(.title2.bold()).foregroundStyle(palette.text)
                            .accessibilityAddTraits(.isHeader)
                        Text(message).foregroundStyle(palette.metadata)
                    }
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                } else {
                    ContentUnavailableView(title, systemImage: symbol, description: Text(message))
                }

                switch state {
                case .emptySource:
                    Button("Film suchen", systemImage: "magnifyingglass", action: onFindMovie)
                        .appearancePrimaryAction(display)
                case .needsMember:
                    Button("Mitglied auswählen", systemImage: "person.crop.circle", action: onSelectMember)
                        .appearancePrimaryAction(display)
                        .accessibilityIdentifier("content.empty.selectMember")
                case .noMissingOwnRatings, .noMatches:
                    restrictionActions
                case .loading:
                    EmptyView()
                }
            }
        }
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("content.empty.\(identifier)")
    }

    private var restrictionActions: some View {
        VStack(spacing: 12) {
            if hasSearch {
                Button("Suche zurücksetzen", action: onClearSearch)
                    .appearanceSecondaryAction(display)
                    .accessibilityIdentifier("content.empty.clearSearch")
            }
            if hasPersonFilter {
                Button("Personenfilter zurücksetzen", action: onClearPersonFilter)
                    .appearanceSecondaryAction(display)
                    .accessibilityIdentifier("content.empty.clearPersonFilter")
            }
            if hasPersonalFilter {
                Button("Alle eigenen Beitragsstände anzeigen", action: onClearPersonalFilter)
                    .appearanceSecondaryAction(display)
                    .accessibilityIdentifier("content.empty.clearPersonalFilter")
            }
        }
    }

    private var title: String {
        switch state {
        case .emptySource: return isBacklog ? "Noch keine Filme im Backlog" : "Noch keine gesehenen Filme"
        case .noMatches: return "Keine Treffer"
        case .noMissingOwnRatings: return "Keine fehlenden Bewertungen gefunden"
        case .needsMember: return "Mitglied auswählen"
        case .loading: return "Filme werden aktualisiert"
        }
    }

    private var message: String {
        switch state {
        case .emptySource:
            return isBacklog
                ? "Suche nach einem Film und schlage ihn für die Gruppe vor."
                : "Füge einen gesehenen Film hinzu, um ihn gemeinsam zu bewerten."
        case .noMatches:
            let explanation = hasPersonalFilter
                ? " Mehrdeutige ältere Beiträge werden nicht als fehlend gewertet."
                : ""
            return "Für diese Suche und Filterkombination wurden keine Filme gefunden. Du kannst jede Einschränkung einzeln zurücksetzen." + explanation
        case .noMissingOwnRatings:
            return "Für dich wurden keine eindeutig fehlenden Beiträge gefunden. Mehrdeutige ältere Beiträge bleiben ohne persönliche Zuordnung."
        case .needsMember:
            return "Wähle ein aktuelles Mitglied dieser Gruppe aus, um fehlende eigene Bewertungen zu finden."
        case .loading:
            return ""
        }
    }

    private var symbol: String {
        switch state {
        case .emptySource: return "film"
        case .noMatches: return "line.3.horizontal.decrease.circle"
        case .noMissingOwnRatings: return "checkmark.circle"
        case .needsMember: return "person.crop.circle.badge.questionmark"
        case .loading: return "arrow.trianglehead.2.clockwise"
        }
    }

    private var identifier: String {
        switch state {
        case .emptySource: return "emptySource"
        case .noMatches: return "noMatches"
        case .noMissingOwnRatings: return "noMissingOwnRatings"
        case .needsMember: return "needsMember"
        case .loading: return "loading"
        }
    }
}
