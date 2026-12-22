import Foundation
internal import SwiftUI

/// The same card renders club and personal values, including empty years.
struct YearInReviewComparisonView: View {
    let comparison: YearInReviewComparison

    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction
    @ScaledMetric(relativeTo: .body) private var columnWidth: CGFloat = 216
    @MovieDetailAccessibility private var accessibility
    @MovieDetailTheme private var theme

    private typealias Labels = YearInReviewComparisonText
    private var personal: Bool { comparison.memberID != nil }
    private var secondary: Color { accessibility.increasedContrast ? theme.text : theme.metadata }

    var body: some View {
        StatsDashboardCard(title: "Vergleich mit dem Vorjahr", systemImage: "calendar") {
            StatsMetricGrid(minimumColumnWidth: columnWidth, spacing: displaySettings.metrics.rowHStackSpacing,
                            forceSingleColumn: textSize.isAccessibilitySize, direction: direction) {
                sample(comparison.selected, key: "selected")
                    .yearInReviewFootprint(.selected)
                sample(comparison.previous, key: "previous")
                    .yearInReviewFootprint(.previous)
            }
            if comparison.leapDayAdjusted {
                Text("Im Vorjahr gab es keinen 29. Februar. Der Vergleich endet dort am 28. Februar.")
                    .font(.footnote)
                    .accessibilityIdentifier("yearInReview.comparison.leapDay")
            }
            YearInReviewDivider()
            Text(verbatim: Labels.filmChange(comparison))
                .font(.headline)
                .accessibilityIdentifier("yearInReview.comparison.films")
                .yearInReviewFootprint(.filmChange)
            Text(verbatim: Labels.averageChange(comparison))
                .accessibilityIdentifier("yearInReview.comparison.average")
                .yearInReviewFootprint(.averageChange)
            YearInReviewDivider()
            genres
            Text("Für beide Zeiträume gilt der heutige Stand eurer Filmsammlung. Wir berücksichtigen nur Beiträge, die sich aktuellen Mitgliedern zuordnen lassen.")
                .font(.footnote)
                .foregroundStyle(secondary)
        }
        .lineLimit(nil)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func sample(_ value: YearInReviewComparisonSample, key: String) -> some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.compactRowVerticalPadding) {
            Text(verbatim: Labels.period(value))
                .font(.subheadline.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("yearInReview.comparison.\(key).range")
            Text(verbatim: Labels.films(value.filmCount, personal: personal))
                .font(.title3.bold())
                .accessibilityIdentifier("yearInReview.comparison.\(key).films")
            StatsWrappingLayout(spacing: displaySettings.metrics.chipContentSpacing, direction: direction) {
                if value.average != nil {
                    Text(personal ? "Dein Schnitt" : "Schnitt")
                }
                Text(verbatim: value.average.map(YearInReviewPersonalText.score) ?? "Keine Note")
                    .monospacedDigit()
                    .accessibilityIdentifier("yearInReview.comparison.\(key).average")
            }
            if value.numericCount > 0 {
                Text(verbatim: Labels.basis(value))
                    .font(.subheadline)
                    .foregroundStyle(secondary)
                    .accessibilityIdentifier("yearInReview.comparison.\(key).basis")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder private var genres: some View {
        Text("Genreanteile in der Filmauswahl")
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
        if !comparison.canCompareGenres {
            Text(verbatim: Labels.missingGenres(comparison))
                .accessibilityIdentifier("yearInReview.comparison.noGenreBasis")
        } else if comparison.genreShiftCount == 0 {
            Text("Die Anteile sind in beiden Zeiträumen gleich.")
                .accessibilityIdentifier("yearInReview.comparison.equalGenres")
        } else {
            Text(comparison.genreShiftCount == 1 ? "Größte Veränderung" : "Größte Veränderungen")
                .font(.subheadline)
            YearInReviewTieView(count: comparison.genreShiftCount, noun: "Genres")
            ForEach(Array(comparison.genreShifts.enumerated()), id: \.element.id) { position, shift in
                if let genre = MovieSelectionGenre.catalog.first(where: { $0.id == shift.id }) {
                    Text(verbatim: Labels.genreChange(shift, name: genre.name))
                        .font(.body.weight(.semibold))
                        .accessibilityIdentifier("yearInReview.comparison.genre.\(position)")
                    Text(verbatim: Labels.genreBasis(shift, in: comparison))
                        .monospacedDigit()
                        .accessibilityIdentifier("yearInReview.comparison.genre.basis.\(position)")
                }
            }
        }
        if comparison.canCompareGenres {
            Text("Nur Filme mit bekanntem Genre zählen. Ein Film kann mehrere Genres haben. Deshalb können die Anteile zusammen über 100 Prozent liegen.")
                .font(.footnote)
                .foregroundStyle(secondary)
        }
    }
}
