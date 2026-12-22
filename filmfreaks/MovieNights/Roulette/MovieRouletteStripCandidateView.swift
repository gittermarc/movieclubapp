internal import SwiftUI

struct MovieRouletteStripCandidateView: View {
    @MovieNightTheme private var theme
    let candidate: MovieRouletteCandidate
    let sourceTitle: String
    let isWinner: Bool
    @EnvironmentObject private var displaySettings: DisplaySettings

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
                .font(isWinner && theme.palette != nil ? .caption.bold() : .caption)
                .foregroundStyle(isWinner ? (theme.palette?.accent ?? .secondary) : theme.metadata)
                .fixedSize(horizontal: false, vertical: true)
        }
        // Keep the existing metrics' 24-point total card inset for centering.
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .movieNightCardSurface()
        .overlay {
            if isWinner { MovieRouletteWinnerOutline(showOnStandard: true) }
        }
    }
}
