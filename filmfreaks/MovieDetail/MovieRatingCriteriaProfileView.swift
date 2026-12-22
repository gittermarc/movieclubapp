//
//  MovieRatingCriteriaProfileView.swift
//  filmfreaks
//
//  Reusable criteria profile for member cards and the review reader.
//

internal import SwiftUI

struct MovieRatingCriteriaProfileView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    @MovieDetailTheme private var theme
    @MovieRatingScoreStyle private var scoreStyle
    let rating: Rating
    let tintColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text("Kriterienprofil")
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.metadata)

            MovieRatingAdaptiveGrid {
                ForEach(RatingCriterion.allCases) { criterion in
                    criterionScoreTile(for: criterion)
                }
            }
        }
        .fontDesign(displaySettings.preferredFontDesign)
    }

    private func criterionScoreTile(for criterion: RatingCriterion) -> some View {
        let score = rating.scores[criterion].flatMap { $0 > 0 ? $0 : nil }

        return VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text(criterion.rawValue)
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 4) {
                HStack(spacing: 4) {
                    ForEach([1, 2, 3], id: \.self) { index in
                        let active = score.map { index <= $0 } ?? false
                        let ink = scoreStyle.criterionMark(tint: tintColor, active: active)
                        Capsule()
                            .fill(active ? ink : Color.clear)
                            .overlay {
                                Capsule().strokeBorder(ink, lineWidth: accessibility.increasedContrast ? 1.5 : 1)
                            }
                            .frame(width: 16, height: 6)
                    }
                }
                .accessibilityHidden(true)

                Spacer(minLength: 2)

                Text(score.map { "\($0)/3" } ?? "–")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(score == nil ? theme.metadata : theme.text)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(score == nil ? "Nicht bewertet" : "Bewertet")
                .font(.caption2)
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(displaySettings.metrics.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            theme.palette?.inset ?? tintColor.opacity(score == nil ? 0.045 : 0.09),
            in: RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius, style: .continuous)
        )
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
            value: score.map { "\($0) von 3" } ?? "Nicht bewertet"
        ))
        .accessibilityIdentifier("rating-criterion-\(criterion.id)")
    }
}
