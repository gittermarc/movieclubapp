internal import SwiftUI

struct MovieNightCompletionFieldsView: View {
    @MovieNightTheme private var theme
    static let withoutMovieSymbol = "xmark.circle"

    @ObservedObject var model: MovieNightCompletionFormModel
    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @State private var choosingMovie = false

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text("Was habt ihr geschaut?").font(.headline).accessibilityAddTraits(.isHeader)
            if let source = model.selectedSource {
                MovieNightCompletionMovieRow(movie: MovieNightMovieRef(movie: source.movie))
                    .accessibilityIdentifier("movieNight.completion.selected-movie")
                if !source.isBacklog {
                    Text("Dieser Film ist bereits in Gesehen. Sein bisheriges Sichtungsdatum und sein Ort bleiben erhalten. Die Angaben unten gelten für diesen Abend.")
                        .font(.callout).foregroundStyle(theme.metadata)
                        .accessibilityIdentifier("movieNight.completion.keeps-watched-data")
                }
            } else if model.draft.choice == .withoutMovie {
                Text("Abschluss ohne Film").accessibilityIdentifier("movieNight.completion.without-selected")
            }
            if !model.requiresContinuation {
                Button { choosingMovie.toggle() } label: {
                    Label("Anderen Film wählen", systemImage: "film.stack")
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .appearanceSecondaryAction(displaySettings)
                .accessibilityValue(choosingMovie ? "Ausgeklappt" : "Eingeklappt")
                .accessibilityIdentifier("movieNight.completion.pick-movie")
                if choosingMovie {
                    MovieNightCompletionMoviePicker(model: model, onSelect: { choosingMovie = false })
                        .padding(.top, 8)
                }
                Button {
                    model.select(.withoutMovie)
                    choosingMovie = false
                } label: {
                    Label("Ohne Film abschließen", systemImage: Self.withoutMovieSymbol)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .accessibilityAddTraits(model.draft.choice == .withoutMovie ? .isSelected : [])
                .accessibilityIdentifier("movieNight.completion.without")
            }
            Divider().overlay(theme.palette?.separator ?? Color.clear)
            Text("Sichtungsdatum").font(.headline).accessibilityAddTraits(.isHeader)
            MovieNightCompletionDatePicker(date: Binding(
                get: { model.draft.watchedDate }, set: { value in model.edit { $0.watchedDate = value } }
            ))
            Text("Vorbelegt ist der geplante Termin. Erst deine Bestätigung schließt den Abend ab.")
                .font(.callout).foregroundStyle(theme.metadata)
            Text("Ort (optional)").font(.headline).accessibilityAddTraits(.isHeader)
            TextField("Optionaler Ort", text: Binding(
                get: { model.draft.location }, set: { value in model.edit { $0.location = value } }
            ), axis: .vertical)
                .movieNightField()
                .frame(minHeight: 44)
                .accessibilityLabel("Ort, optional")
                .accessibilityIdentifier("movieNight.completion.location")
        }
        .fixedSize(horizontal: false, vertical: true)
        .disabled(!model.canEdit)
        .padding(displaySettings.metrics.cardPadding)
        .movieNightCardSurface()
        .onChange(of: movieStore.movies) { _, _ in choosingMovie = choosingMovie && model.canEdit }
    }
}
