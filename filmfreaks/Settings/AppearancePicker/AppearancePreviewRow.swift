internal import SwiftUI
internal import UIKit

/// Local examples only. The compact row intentionally has no group rating.
struct AppearancePreviewRow: View {
    let palette: AppearancePalette
    let compact: Bool
    @EnvironmentObject private var display: DisplaySettings

    private var metrics: DisplaySettings.LayoutMetrics { display.metrics }
    private var spacing: CGFloat {
        compact ? metrics.compactRowHStackSpacing : metrics.rowHStackSpacing
    }

    var body: some View {
        let cards = display.cardStyle == .cards
        let fill = palette.cardColor(standard: Color(.systemBackground))
        ViewThatFits(in: .horizontal) {
            HStack(spacing: spacing) {
                poster
                details.fixedSize()
                Spacer(minLength: 0)
                rating.fixedSize()
            }
            VStack(alignment: .leading, spacing: metrics.cardInnerSpacing) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: spacing) {
                        poster
                        details
                    }.fixedSize()
                    VStack(alignment: .leading, spacing: 6) {
                        poster
                        details
                    }
                }
                rating
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, cards ? metrics.rowPadding : 2)
        .padding(.vertical, compact ? metrics.compactRowVerticalPadding : metrics.rowPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cards ? fill : .clear, in: RoundedRectangle(cornerRadius: display.cardCornerRadius))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var poster: some View {
        if !compact || display.showPosterInCompactList {
            RoundedRectangle(cornerRadius: display.posterCornerRadius, style: .continuous)
                .fill(palette.softAccent)
                .frame(width: compact ? 34 : 50, height: compact ? 50 : 75)
                .overlay {
                    Image(systemName: compact ? "film" : "movieclapper")
                        .font(.system(size: compact ? 16 : 22))
                        .foregroundStyle(palette.primaryAction == nil ? palette.text : palette.accent)
                }
                .accessibilityHidden(true)
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(compact ? "Dune" : "Inception")
                .font(compact ? .subheadline.weight(.semibold) : .headline)
                .foregroundStyle(palette.text)
            if display.showMovieYearInLists {
                Text(compact ? "2021" : "2010")
            }
            if display.showWatchedDate {
                Text(compact ? "Gesehen am 12.06.26" : "Gesehen am 03.02.26")
            }
            if display.showWatchedLocation { Text(compact ? "Autokino" : "Zu Hause") }
            if display.showSuggestedBy { Text(compact ? "Vorgeschlagen von Alex" : "Vorgeschlagen von Sam") }
        }
        .font(.caption)
        .foregroundStyle(palette.metadata)
    }

    @ViewBuilder private var rating: some View {
        if display.showRatings {
            let group = display.ratingDisplayMode == .ratingAverage ? 8.6 : 8.0
            let fallback: Double? = display.showTMDbRatingsInLists ? 9.1 : nil
            VStack(alignment: .leading, spacing: 2) {
                Text(compact ? (fallback == nil ? "Ohne Wertung" : "TMDb") : "Gruppe")
                    .font(.caption)
                    .foregroundStyle(palette.metadata)
                RatingBadgeView(value: compact ? fallback : group,
                                font: compact ? .subheadline.weight(.semibold) : .headline,
                                isCompactContext: compact, placeholder: "–",
                                surfacePalette: palette.style == .standard ? nil : palette)
            }
        }
    }
}
