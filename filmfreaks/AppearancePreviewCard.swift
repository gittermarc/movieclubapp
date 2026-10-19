//
//  AppearancePreviewCard.swift
//  filmfreaks
//
//  Created by Marc Fechner on 03.02.26.
//

internal import SwiftUI

struct AppearancePreviewCard: View {

    @EnvironmentObject private var displaySettings: DisplaySettings

    private var m: DisplaySettings.LayoutMetrics { displaySettings.metrics }

    var body: some View {
        VStack(alignment: .leading, spacing: m.cardInnerSpacing + 4) {

            HStack(spacing: m.cardInnerSpacing + 2) {
                Label("So sieht’s aus", systemImage: "paintbrush")
                    .font(.headline)
                Spacer()
                Text("Live")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(displaySettings.tintColor.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius))
            }

            VStack(spacing: m.cardInnerSpacing + 4) {
                previewDetailRow
                Divider().opacity(0.4)
                previewCompactRow
            }

            Text("Beispielwerte. Gruppen-Durchschnitt: \(displaySettings.ratingDisplayMode.label).")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("appearance.preview.ratingMode")
        }
        .padding(m.cardPadding + 4)
        .background(
            RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
                .fill(Color(.secondarySystemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var previewDetailRow: some View {
        let metaLine: String? = {
            var parts: [String] = []
            if displaySettings.showMovieYearInLists { parts.append("2010") }
            if displaySettings.showWatchedDate { parts.append("03.02.26") }
            if displaySettings.showWatchedLocation { parts.append("Couch") }
            return parts.isEmpty ? nil : parts.joined(separator: " • ")
        }()

        let row = HStack(spacing: m.rowHStackSpacing) {
            posterPlaceholder(size: CGSize(width: 50, height: 75))

            VStack(alignment: .leading, spacing: 2) {
                Text("Inception")
                    .font(.headline)
                    .lineLimit(1)

                if let metaLine {
                    Text(metaLine)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if displaySettings.showSuggestedBy {
                    Text("Vorgeschlagen von: Marc")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            if displaySettings.showRatings {
                let value: Double = displaySettings.ratingDisplayMode == .ratingAverage ? 8.6 : 8.0
                RatingBadgeView(value: value, font: .headline, isCompactContext: false, placeholder: "-")
            }
        }

        if displaySettings.cardStyle == .cards {
            row
                .padding(m.rowPadding)
                .background(
                    RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
                        .fill(Color(.systemBackground))
                )
        } else {
            row
                .padding(.vertical, 6)
                .padding(.horizontal, 4)
        }
    }

    @ViewBuilder
    private var previewCompactRow: some View {
        let row = HStack(spacing: m.compactRowHStackSpacing) {
            if displaySettings.showPosterInCompactList {
                posterPlaceholder(size: CGSize(width: 34, height: 50))
            }

            Text("Dune: Part Two")
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)

            Spacer()

            if displaySettings.showRatings {
                if displaySettings.showTMDbRatingsInLists {
                    // Preview: als ob hier kein Gruppenwert vorhanden ist und TMDb als Fallback greift
                    let value: Double = 9.1
                    RatingBadgeView(
                        value: value,
                        font: .subheadline.weight(.semibold),
                        isCompactContext: true,
                        placeholder: "-"
                    )
                } else {
                    // Wenn TMDb in Listen deaktiviert ist, bleibt bei fehlendem Gruppenwert nur „-”
                    RatingBadgeView(
                        value: nil,
                        font: .subheadline.weight(.semibold),
                        isCompactContext: true,
                        placeholder: "-"
                    )
                }
            }
        }

        if displaySettings.cardStyle == .cards {
            row
                .padding(.vertical, m.compactRowVerticalPadding)
                .padding(.horizontal, m.rowPadding)
                .background(
                    RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
                        .fill(Color(.systemBackground))
                )
        } else {
            row
                .padding(.vertical, m.compactRowVerticalPadding)
                .padding(.horizontal, 4)
        }
    }

    private func posterPlaceholder(size: CGSize) -> some View {
        RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius)
            .fill(Color.gray.opacity(0.18))
            .frame(width: size.width, height: size.height)
            .overlay {
                Image(systemName: "film")
                    .foregroundStyle(.secondary)
            }
    }

    // Rating-Badge wird über `RatingBadgeView` gerendert (Style kommt aus `DisplaySettings`).
}
