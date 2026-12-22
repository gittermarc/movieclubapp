//
//  StatsView+Cards.RatingDimensions.swift
//  filmfreaks
//
//  Rating-dimension cards for StatsView.
//

internal import SwiftUI

extension StatsView {

    var ratingDimensionsCard: some View {
        StatsDashboardCard(title: "Bewertungskriterien", systemImage: "slider.horizontal.3") {
            VStack(alignment: .leading, spacing: 12) {
                if strongestCriterion == nil,
                   weakestCriterion == nil,
                   mostControversialCriterion == nil,
                   criterionReviewerHighlight == nil {
                    Text("Noch nicht genug Kriterien-Bewertungen für belastbare Insights.")
                        .font(.subheadline)
                        .foregroundStyle(statsTheme.metadata)
                } else {
                    if let strongestCriterion {
                        criterionInsightRow(
                            title: "Stärkstes Kriterium",
                            subtitle: strongestCriterion.criterion.rawValue,
                            detail: "\(strongestCriterion.ratingsCount) Einzelwertungen • Gruppen-Ø \(criterionAverageText(strongestCriterion.averageScore))",
                            systemImage: "star.fill",
                            badgeText: criterionAverageText(strongestCriterion.averageScore),
                            badgeBackground: statsTheme.badge(.green)
                        )
                    }

                    if let weakestCriterion {
                        criterionInsightRow(
                            title: "Schwächstes Kriterium",
                            subtitle: weakestCriterion.criterion.rawValue,
                            detail: "\(weakestCriterion.ratingsCount) Einzelwertungen • Gruppen-Ø \(criterionAverageText(weakestCriterion.averageScore))",
                            systemImage: "arrow.down.circle.fill",
                            badgeText: criterionAverageText(weakestCriterion.averageScore),
                            badgeBackground: statsTheme.badge(.orange)
                        )
                    }

                    if let mostControversialCriterion {
                        criterionInsightRow(
                            title: "Kontroversestes Kriterium",
                            subtitle: mostControversialCriterion.criterion.rawValue,
                            detail: "\(mostControversialCriterion.ratingsCount) Einzelwertungen • Streuung \(String(format: "%.2f", mostControversialCriterion.standardDeviation))",
                            systemImage: "waveform.path.ecg",
                            badgeText: mostControversialCriterion.isMeaningfullyControversial ? "umstritten" : "ruhig",
                            badgeBackground: mostControversialCriterion.isMeaningfullyControversial ? statsTheme.badge(.purple) : statsTheme.chip
                        )
                    }

                    if let criterionReviewerHighlight {
                        criterionInsightRow(
                            title: "Persönlicher Schwerpunkt",
                            subtitle: "\(criterionReviewerHighlight.reviewerName) feiert \(criterionReviewerHighlight.criterion.rawValue)",
                            detail: "\(criterionReviewerHighlight.ratingsCount) Wertungen • Person \(criterionAverageText(criterionReviewerHighlight.reviewerAverageScore)) vs Gruppe \(criterionAverageText(criterionReviewerHighlight.groupAverageScore))",
                            systemImage: "person.crop.circle.badge.plus",
                            badgeText: "+\(String(format: "%.2f", criterionReviewerHighlight.averageDelta))",
                            badgeBackground: statsTheme.badge(.blue)
                        )
                    }
                }
            }
        }
    }

    @ViewBuilder
    func criterionInsightRow(
        title: String,
        subtitle: String,
        detail: String,
        systemImage: String,
        badgeText: String,
        badgeBackground: Color
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .font(.subheadline)
                .foregroundStyle(statsTheme.metadata)
                .frame(width: 20, height: 20)

            VStack(alignment: .leading, spacing: 4) {
                VStack(alignment: .leading, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.subheadline.weight(.semibold))

                        Text(subtitle)
                            .font(.subheadline)
                    }

                    Text(badgeText)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(badgeBackground)
                        .clipShape(Capsule())
                }

                Text(detail)
                    .font(.caption)
                    .foregroundStyle(statsTheme.metadata)
            }
        }
        .padding(12)
        .background(statsTheme.inset)
        .clipShape(RoundedRectangle(cornerRadius: statsTheme.palette == nil ? 16 : displaySettings.cardCornerRadius))
    }

    func criterionAverageText(_ value: Double) -> String {
        String(format: "%.2f/3", value)
    }
}
