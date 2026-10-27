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
    let rating: Rating
    let tintColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text("Kriterienprofil")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            MovieRatingAdaptiveGrid {
                ForEach(RatingCriterion.allCases) { criterion in
                    criterionScoreTile(for: criterion)
                }
            }
        }
        .fontDesign(displaySettings.preferredFontDesign)
    }

    private func criterionScoreTile(for criterion: RatingCriterion) -> some View {
        let score = rating.scores[criterion] ?? 0

        return VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text(criterion.rawValue)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 4) {
                HStack(spacing: 4) {
                    ForEach(1...3, id: \.self) { index in
                        Capsule()
                            .fill(index <= score ? tintColor : Color.secondary.opacity(accessibility.increasedContrast ? 0.4 : 0.14))
                            .frame(width: 16, height: 4)
                    }
                }
                .accessibilityHidden(true)

                Spacer(minLength: 2)

                Text(score == 0 ? "–" : "\(score)/3")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(score == 0 ? Color.secondary : Color.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(score == 0 ? "Nicht bewertet" : "Bewertet")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(displaySettings.metrics.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            tintColor.opacity(score == 0 ? 0.045 : 0.09),
            in: RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius, style: .continuous)
        )
        .overlay {
            if accessibility.increasedContrast {
                RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius, style: .continuous)
                    .stroke(MovieRatingCardStyle.border(tint: tintColor, accessibility: accessibility), lineWidth: 1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(MovieRatingAccessibility.criterionLabel(
            name: criterion.rawValue,
            value: score == 0 ? "Nicht bewertet" : "\(score) von 3"
        ))
        .accessibilityIdentifier("rating-criterion-\(criterion.id)")
    }
}
