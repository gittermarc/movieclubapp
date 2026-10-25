import Foundation
internal import SwiftUI

struct MovieNightSchedulingSummaryView: View {
    @ObservedObject var model: MovieNightSchedulingFormModel
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @Environment(\.timeZone) private var timeZone

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Label(model.title, systemImage: model.releasesScheduling ? "pin.slash" : "pin")
                .font(.title2.bold()).accessibilityAddTraits(.isHeader)
            Text(model.baseline.proposedStart.formatted(Date.FormatStyle(locale: locale,
                calendar: calendar, timeZone: timeZone).weekday(.wide).day().month(.wide).year().hour().minute()))
                .font(.headline)
            Text(model.responseSummary).font(.headline)
                .accessibilityIdentifier("movieNight.scheduling.counts")
            Text(model.explanation).font(.body)
                .accessibilityIdentifier("movieNight.scheduling.explanation")
            if let movie = model.baseline.suggestedMovie {
                MovieNightSelectedMovieRowView(movie: movie)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(displaySettings.metrics.cardPadding)
        .movieNightCardSurface()
    }
}
