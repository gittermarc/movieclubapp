//
//  MovieRatingsGroupSummaryCard.swift
//  filmfreaks
//
//  Group-level overview for the ratings sheet.
//

internal import SwiftUI

struct MovieRatingsGroupSummaryCard: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale
    @MovieDetailAccessibility private var accessibility
    @MovieDetailTheme private var theme
    @MovieRatingScoreStyle private var scoreStyle
    let summary: MovieRatingGroupSummary
    let tintColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            header

            MovieRatingAdaptiveGrid(minimumColumnWidth: 180) {
                metric(
                    title: "Kriterien Ø",
                    value: averageText(summary.averageRating),
                    count: summary.criteriaRatingsCount,
                    icon: "slider.horizontal.3",
                    color: theme.palette?.accent ?? tintColor
                )

                metric(
                    title: "Fazit Ø",
                    value: roundedFazit == nil ? "–" : averageText(summary.averageFazit),
                    count: roundedFazit == nil ? 0 : summary.fazitRatingsCount,
                    icon: "sparkles",
                    color: MovieRatingFazitScale.color(for: roundedFazit),
                    isFazit: true
                )
            }

            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                Text("Kriterienprofil")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.metadata)

                MovieRatingAdaptiveGrid {
                    ForEach(RatingCriterion.allCases) { criterion in
                        criterionMetric(for: criterion)
                    }
                }
            }
        }
        .padding(displaySettings.metrics.rowHStackSpacing)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fontDesign(displaySettings.preferredFontDesign)
        .modifier(MovieRatingCardFrame(tint: tintColor, radius: displaySettings.cardCornerRadius))
    }

    @ViewBuilder
    private var header: some View {
        if dynamicTypeSize.isAccessibilitySize {
            stackedHeader
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: displaySettings.metrics.cardInnerSpacing) {
                    headerTitle.fixedSize()
                    Spacer(minLength: 0)
                    contributionCount.fixedSize()
                }
                stackedHeader
            }
        }
    }

    private var stackedHeader: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            headerTitle
            contributionCount
        }
    }

    private var headerTitle: some View {
        Text("Gruppenwertung")
            .font(.subheadline.weight(.bold))
            .foregroundStyle(theme.text)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }

    private var contributionCount: some View {
        Text("\(summary.ratingsCount) \(summary.ratingsCount == 1 ? "Beitrag" : "Beiträge")")
            .font(.caption.weight(.semibold))
            .foregroundStyle(theme.metadata)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var roundedFazit: Int? {
        guard let value = summary.averageFazit, value > 0 else { return nil }
        return max(1, Int(value.rounded()))
    }

    private func metric(title: String, value: String, count: Int, icon: String,
                        color: Color, isFazit: Bool = false) -> some View {
        let pair = isFazit
            ? scoreStyle.badge(color: color, selected: roundedFazit != nil)
            : AppearanceColorPair(fill: theme.palette?.softAccent ?? color.opacity(0.14), foreground: color)
        return HStack(alignment: .top, spacing: displaySettings.metrics.cardInnerSpacing) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(pair.foreground)
                .frame(minWidth: 28, minHeight: 28)
                .background(pair.fill, in: Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)

                Text(value)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)

                Text("\(count) \(count == 1 ? "Wertung" : "Wertungen")")
                    .font(.caption2)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(displaySettings.metrics.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.palette?.inset ?? color.opacity(0.09),
                    in: RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(MovieRatingAccessibility.metricLabel(
            title: title, value: value == "–" ? "Kein Zahlenwert vergeben" : value, count: count
        ))
    }

    private func criterionMetric(for criterion: RatingCriterion) -> some View {
        let average = summary.criterionAverages[criterion]
        let count = summary.criterionRatingsCounts[criterion] ?? 0

        return VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text(criterion.rawValue)
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)

            if let average {
                Text("\(numberText(average))/3")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("–")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(theme.metadata)
            }

            if count > 0 {
                Text("\(count) \(count == 1 ? "Beitrag" : "Beiträge")")
                    .font(.caption2)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(displaySettings.metrics.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.palette?.inset ?? tintColor.opacity(0.08),
                    in: RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius, style: .continuous))
        .overlay {
            if accessibility.increasedContrast {
                RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius, style: .continuous)
                    .stroke(MovieRatingCardStyle.border(tint: tintColor, accessibility: accessibility,
                                                        palette: theme.palette), lineWidth: 1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(MovieRatingAccessibility.criterionLabel(
            name: criterion.rawValue,
            value: average.map { "\(numberText($0)) von 3" } ?? "Nicht bewertet",
            count: count
        ))
        .accessibilityIdentifier("group-criterion-\(criterion.id)")
    }

    private func averageText(_ value: Double?) -> String {
        guard let value else {
            return "–"
        }

        return "\(numberText(value)) / 10"
    }

    private func numberText(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)).locale(locale))
    }
}
