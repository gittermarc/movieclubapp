import Foundation
internal import SwiftUI

struct MovieNightEditFieldsView: View {
    @MovieNightTheme private var theme
    @ObservedObject var model: MovieNightEditFormModel
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            fieldCard("Wann?") {
                Text("Ursprünglicher Termin").font(.subheadline.weight(.semibold))
                Text(model.baseline.proposedStart, format: .dateTime.weekday(.wide).day().month(.wide).year().hour().minute())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(Text("Ursprünglicher Termin: \(model.baseline.proposedStart, format: .dateTime.day().month(.wide).year().hour().minute())"))
                MovieNightStartFieldsView(start: Binding(get: { model.draft.start }, set: { value in model.edit { $0.start = value } }))
                    .disabled(!model.canEdit)
                if model.draft.start <= model.now() {
                    Label("Der vorgesehene Beginn liegt in der Vergangenheit. Eine Korrektur bestätigt keine Durchführung.", systemImage: "clock")
                        .font(.callout).foregroundStyle(theme.metadata)
                }
            }
            fieldCard("Film") {
                if let movie = model.selectedMovie {
                    MovieNightSelectedMovieRowView(movie: movie, onClear: { model.select(nil) })
                        .disabled(!model.canEdit)
                        .accessibilityIdentifier("movieNight.edit.selected-movie")
#if DEBUG
                    if AppShellUITestConfiguration.usesNightRecommendations {
                        Text(verbatim: movie.movieId.uuidString)
                            .font(.caption2)
                            .accessibilityIdentifier("movieNight.edit.draftMovieID")
                    }
#endif
                } else { Text("Kein Film ausgewählt").foregroundStyle(theme.metadata) }
                if let notice = model.historicalMovieNotice { Text(notice).font(.callout).foregroundStyle(theme.metadata) }
                if let issue = model.selectionIssue { Text(issue).font(.callout) }
                NavigationLink {
                    MovieNightEditMoviePicker(model: model)
                } label: {
                    Label("Film aus dem Backlog wählen", systemImage: "film.stack")
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .disabled(!model.canEdit || model.choices.isEmpty)
                .accessibilityIdentifier("movieNight.edit.choose-movie")
                if model.choices.isEmpty { Text("Aktuell ist kein zulässiger Backlog-Film verfügbar.").font(.callout).foregroundStyle(theme.metadata) }
            }
            fieldCard("Notiz") {
                TextField("Optionale Notiz", text: Binding(get: { model.draft.note }, set: { value in model.edit { $0.note = value; $0.removesNote = false } }), axis: .vertical)
                    .movieNightField()
                    .lineLimit(3...12).frame(minHeight: 44)
                    .disabled(!model.canEdit)
                    .accessibilityIdentifier("movieNight.edit.note")
                if !model.draft.note.isEmpty || (model.baseline.note != nil && !model.draft.removesNote) {
                    Button("Notiz entfernen", role: .destructive) { model.edit { $0.note = ""; $0.removesNote = true } }
                        .frame(minHeight: 44).disabled(!model.canEdit)
                        .accessibilityIdentifier("movieNight.edit.remove-note")
                }
            }
            fieldCard("Änderungen vor dem Speichern") {
                MovieNightEditSummaryView(model: model)
            }
        }
    }

    private func fieldCard<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            content()
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(displaySettings.metrics.cardPadding)
        .movieNightCardSurface()
    }
}
