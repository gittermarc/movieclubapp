//
//  StatsView+Cards.PickInsights.swift
//  filmfreaks
//
//  Recommendation cards for StatsView.
//

internal import SwiftUI

extension StatsView {

    var pickInsightsCard: some View {
        StatsDashboardCard(title: "Nächster Filmabend", systemImage: "sparkles") {
            VStack(alignment: .leading, spacing: 12) {
                if safePick == nil, daringPick == nil, crowdPleaser == nil {
                    Text("Noch nicht genug belastbare Bewertungen für Auswahl-Insights.")
                        .font(.subheadline)
                        .foregroundStyle(statsTheme.metadata)
                } else {
                    Text("Keine doppelte Topliste: Hier zählen Bewertung, Konsens und Polarisierung gemeinsam.")
                        .font(.caption)
                        .foregroundStyle(statsTheme.metadata)

                    if let safePick {
                        pickInsightRow(
                            title: "Safe Pick",
                            subtitle: "Stark bewertet, wenig Streit",
                            insight: safePick,
                            badgeText: "Sicher",
                            badgeBackground: statsTheme.badge(.green)
                        )
                    }

                    if let daringPick {
                        pickInsightRow(
                            title: "Mutiger Pick",
                            subtitle: "Polarisiert, aber spannend",
                            insight: daringPick,
                            badgeText: "Mutig",
                            badgeBackground: statsTheme.badge(.orange)
                        )
                    }

                    if let crowdPleaser {
                        pickInsightRow(
                            title: "Crowdpleaser",
                            subtitle: "Breit getragen in der Gruppe",
                            insight: crowdPleaser,
                            badgeText: "Gruppe",
                            badgeBackground: statsTheme.badge(.blue)
                        )
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func pickInsightRow(
        title: String,
        subtitle: String,
        insight: StatsPickInsight,
        badgeText: String,
        badgeBackground: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))

                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(statsTheme.metadata)
                }

                Text(badgeText)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(badgeBackground)
                    .clipShape(Capsule())
            }

            movieRow(
                insight.movie,
                trailingText: String(format: "%.1f", insight.averageRating),
                trailingBackground: statsTheme.palette?.softAccent ?? displaySettings.tintSoftBackground
            )

            StatsWrappingLayout(spacing: displaySettings.metrics.chipContentSpacing, direction: layoutDirection) {
                pickMetricChip(
                    text: String(format: "Ø %.1f", insight.averageRating),
                    background: statsTheme.palette?.softAccent ?? displaySettings.tintSoftBackground
                )

                pickMetricChip(
                    text: "\(insight.ratingsCount) Bewertungen",
                    background: statsTheme.chip
                )

                pickMetricChip(
                    text: String(format: "±%.1f", insight.standardDeviation),
                    background: statsTheme.chip
                )
            }
        }
        .padding(12)
        .background(statsTheme.inset)
        .clipShape(RoundedRectangle(cornerRadius: statsTheme.palette == nil ? 16 : displaySettings.cardCornerRadius))
    }

    @ViewBuilder
    private func pickMetricChip(text: String, background: Color) -> some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .monospacedDigit()
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(background)
            .clipShape(Capsule())
    }
}
