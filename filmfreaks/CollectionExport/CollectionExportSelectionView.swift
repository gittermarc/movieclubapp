internal import SwiftUI

struct CollectionExportSelectionView: View {
    @MovieDetailTheme private var theme
    let form: CollectionExportForm
    let choose: (CollectionExportChoice) -> Void
    let prepare: () -> Void

    private var options: CollectionExportOptions { form.options }

    var body: some View {
        CollectionExportPanel(title: "Filmlisten") {
            row("Gesehen und Backlog", "movies.both", options.movies == .both, .movies(.both))
            row("Gesehen", "movies.watched", options.movies == .watched, .movies(.watched))
            row("Backlog", "movies.backlog", options.movies == .backlog, .movies(.backlog))
        }
        ratings
        if form.showsBacklogChoice { backlog }
        fields
        formats
        if options.needsBacklogDecision {
            Text("Entscheide zuerst, ob du die verborgenen Bewertungen im Backlog einschließen möchtest.")
                .font(.callout.weight(.medium))
        }
        CollectionExportAction(title: "Datei vorbereiten", id: "export.prepare", emphasized: true, perform: prepare)
            .disabled(!form.canPrepare)
            .opacity(form.canPrepare || theme.palette != nil ? 1 : 0.65)
            .accessibilityHint("Erstellt die Datei zur Prüfung auf diesem Gerät.")
    }

    private var ratings: some View {
        CollectionExportPanel(title: "Bewertungen") {
            row("Nur Filme", "ratings.none", options.ratings == .none, .ratings(.none))
            row("Nur meine Bewertungen", "ratings.mine", options.ratings == .mine, .ratings(.mine))
                .disabled(!form.canChooseMine)
            row("Alle Clubbewertungen", "ratings.all", options.ratings == .all, .ratings(.all))
            if !form.canChooseMine {
                Text("Für eigene Bewertungen brauchst du ein eindeutig ausgewähltes Mitglied dieser Gruppe.")
                    .font(.callout)
            }
            if options.reducedToFilmsOnly {
                Text("Ohne die verborgenen Bewertungen enthält der Backlog nur Filme.")
                    .font(.callout)
            }
            CollectionExportDivider()
            Text("Alle Clubbewertungen umfassen auch fremde, ältere und mehrfache Beiträge. Mit Namen und Kommentaren kannst du persönliche Informationen anderer weitergeben.")
                .font(.callout)
            CollectionExportAction(title: "Alle Clubbewertungen mit Namen und Kommentaren", id: "export.full") {
                choose(.full)
            }
            .accessibilityHint("Wählt diese drei Optionen. Sichtungsorte und Backlog bleiben eigene Entscheidungen.")
        }
    }

    private var backlog: some View {
        CollectionExportPanel(title: "Verborgene Bewertungen im Backlog") {
            Text("Sollen auch Beiträge in die Datei, die im Filmdetail verborgen bleiben?")
                .font(.callout)
            row("Einschließen", "backlog.include", options.backlogDecision == .include, .backlog(.include))
            row("Ausschließen", "backlog.exclude", options.backlogDecision == .exclude, .backlog(.exclude))
            if options.movies == .backlog {
                Text("Wenn du sie ausschließt, werden nur die Filme im Backlog übernommen.")
                    .font(.callout)
            }
        }
    }

    private var fields: some View {
        CollectionExportPanel(title: "Zusatzfelder") {
            row("Namen der Bewertenden", "names", options.reviewerNames, .names, independent: true)
                .disabled(options.ratings == .none)
            row("Vollständige Kommentare", "comments", options.comments, .comments, independent: true)
                .disabled(options.ratings == .none)
            row("Sichtungsorte", "locations", options.locations, .locations, independent: true)
                .disabled(options.movies == .backlog)
            if options.ratings == .none {
                Text("Namen und Kommentare stehen zur Wahl, sobald du Bewertungen auswählst.")
                    .font(.callout)
            } else if !options.comments {
                Text("Reine Textbewertungen bleiben als eigene Beiträge erhalten. Der Kommentartext entfällt.")
                    .font(.callout)
            }
            if options.movies == .backlog {
                Text("Sichtungsorte gibt es nur bei gesehenen Filmen.").font(.callout)
            }
            Text("Auch ohne Namen können Kommentare, Orte und die Kombination der Filme Personen erkennbar machen.")
                .font(.callout)
        }
    }

    private var formats: some View {
        CollectionExportPanel(title: "Dateiformat") {
            format(.json, id: "format.json")
            explanation("Für die Weiterverarbeitung mit Beiträgen je Film.")
            format(.csv(.semicolon), id: "format.semicolon")
            explanation("Für Tabellen mit Semikolon als Trennzeichen.")
            format(.csv(.comma), id: "format.comma")
            explanation("Für Tabellen mit Komma als Trennzeichen.")
            if form.format.separator != nil {
                CollectionExportDivider()
                Text("CSV wiederholt die Filmdaten für jeden Beitrag. Filme ohne Beiträge haben je eine Zeile. Bestimmte Textzellen erhalten das Präfix \(CollectionExportCSVText.marker), etwa zum Schutz vor Tabellenformeln.")
                    .font(.callout)
            }
        }
    }

    private func explanation(_ label: LocalizedStringKey) -> some View {
        Text(label)
            .font(.callout)
            .foregroundStyle(theme.palette?.metadata ?? .primary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func format(_ value: CollectionExportFormat, id: String) -> some View {
        row(value.title, id, form.format == value, .format(value))
    }

    private func row(_ title: String, _ key: String, _ selected: Bool, _ action: CollectionExportChoice,
                     independent: Bool = false) -> some View {
        CollectionExportOptionRow(title: title, id: "export." + key, selected: selected, independent: independent) {
            choose(action)
        }
    }
}
