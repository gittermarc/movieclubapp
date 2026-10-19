internal import SwiftUI

struct MovieRouletteStripCandidateView: View {
    let candidate: MovieRouletteCandidate
    let sourceTitle: String
    let isWinner: Bool
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Color.clear
                .aspectRatio(1 / 1.48, contentMode: .fit)
                .overlay {
                    GeometryReader { proxy in
                        GoalPosterTileView(posterURL: candidate.posterURL, size: proxy.size,
                            cornerRadius: displaySettings.cardCornerRadius)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    Text(candidate.year).font(.caption2.weight(.semibold))
                        .padding(6).movieNightInsetSurface().padding(6)
                }
            Text(candidate.title)
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            Text(isWinner ? "Gewinner" : sourceTitle)
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        // Keep the existing metrics' 24-point total card inset for centering.
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .movieNightCardSurface()
        .overlay {
            if isWinner {
                RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
                    .strokeBorder(accessibility.increasedContrast ? Color.primary : displaySettings.tintColor, lineWidth: 2)
                    .allowsHitTesting(false)
            }
        }
    }
}
